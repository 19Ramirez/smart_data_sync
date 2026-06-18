const express = require('express');
const { Pool } = require('pg');
const cors = require('cors');
const dotenv = require('dotenv');

dotenv.config();

const app = express();
const port = process.env.PORT || 8080;

// CORS para conexiones externas
app.use(cors({
    origin: '*',
    methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Accept']
}));

app.use(express.json({ limit: '10mb' }));

// Configurar PostgreSQL
const pool = new Pool({
    host: process.env.DB_HOST || 'localhost',
    port: process.env.DB_PORT || 5432,
    database: process.env.DB_NAME || 'smart_data_sync',
    user: process.env.DB_USER || 'app_user',
    password: process.env.DB_PASSWORD || 'app_password_123',
});

console.log('🚀 Iniciando servidor...');

// Health check
app.get('/api/health', async (req, res) => {
    try {
        await pool.query('SELECT NOW()');
        res.json({ status: 'ok', timestamp: new Date().toISOString() });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Sincronizar datos
app.post('/api/sync', async (req, res) => {
    const { digests, deviceId } = req.body;

    if (!digests || !Array.isArray(digests)) {
        return res.status(400).json({ error: 'Datos inválidos' });
    }

    if (digests.length === 0) {
        return res.json({ success: true, server_ids: {} });
    }

    const client = await pool.connect();
    const serverIds = {};
    let successCount = 0;

    try {
        await client.query('BEGIN');

        for (const digest of digests) {
            const { localId, title, content, createdAt, operation, serverId } = digest;

            if (operation === 'delete' && serverId) {
                await client.query(
                    'UPDATE digests SET deleted = true, updated_at = CURRENT_TIMESTAMP WHERE id = $1',
                    [serverId]
                );
                successCount++;
                serverIds[localId] = serverId;
            } else if (operation === 'update' && serverId) {
                const result = await client.query(
                    `UPDATE digests 
                     SET title = $1, content = $2, updated_at = CURRENT_TIMESTAMP 
                     WHERE id = $3 AND deleted = false
                     RETURNING id`,
                    [title, content, serverId]
                );
                if (result.rows.length > 0) {
                    successCount++;
                    serverIds[localId] = serverId;
                } else {
                    const insertResult = await client.query(
                        `INSERT INTO digests (title, content, created_at) 
                         VALUES ($1, $2, $3) RETURNING id`,
                        [title, content, createdAt || new Date().toISOString()]
                    );
                    successCount++;
                    serverIds[localId] = insertResult.rows[0].id;
                }
            } else {
                const result = await client.query(
                    `INSERT INTO digests (title, content, created_at) 
                     VALUES ($1, $2, $3) RETURNING id`,
                    [title, content, createdAt || new Date().toISOString()]
                );
                successCount++;
                serverIds[localId] = result.rows[0].id;
            }
        }

        await client.query('COMMIT');
        console.log(`✅ Sincronizados ${successCount} registros`);
        res.json({ success: true, server_ids: serverIds });

    } catch (err) {
        await client.query('ROLLBACK');
        console.error('❌ Error:', err.message);
        res.status(500).json({ success: false, error: err.message });
    } finally {
        client.release();
    }
});

// Obtener todos los digests
app.get('/api/digests', async (req, res) => {
    try {
        const result = await pool.query(
            `SELECT id, title, content, created_at 
             FROM digests 
             WHERE deleted = false 
             ORDER BY created_at DESC`
        );
        console.log(`📊 Enviados ${result.rows.length} registros`);
        res.json(result.rows);
    } catch (err) {
        console.error('❌ Error:', err.message);
        res.status(500).json({ error: err.message });
    }
});

// Crear digest
app.post('/api/digests', async (req, res) => {
    const { title, content, createdAt } = req.body;

    if (!title || !content) {
        return res.status(400).json({ error: 'Título y contenido son requeridos' });
    }

    try {
        const result = await pool.query(
            `INSERT INTO digests (title, content, created_at) 
             VALUES ($1, $2, $3) RETURNING *`,
            [title, content, createdAt || new Date().toISOString()]
        );
        console.log(`✅ Creado ID: ${result.rows[0].id}`);
        res.status(201).json(result.rows[0]);
    } catch (err) {
        console.error('❌ Error:', err.message);
        res.status(500).json({ error: err.message });
    }
});

// Actualizar digest
app.put('/api/digests/:id', async (req, res) => {
    const { id } = req.params;
    const { title, content } = req.body;

    try {
        const result = await pool.query(
            `UPDATE digests 
             SET title = $1, content = $2, updated_at = CURRENT_TIMESTAMP 
             WHERE id = $3 AND deleted = false 
             RETURNING *`,
            [title, content, id]
        );

        if (result.rows.length > 0) {
            console.log(`✏️ Actualizado ID: ${id}`);
            res.json(result.rows[0]);
        } else {
            res.status(404).json({ error: 'Digest no encontrado' });
        }
    } catch (err) {
        console.error('❌ Error:', err.message);
        res.status(500).json({ error: err.message });
    }
});

// Eliminar digest
app.delete('/api/digests/:id', async (req, res) => {
    const { id } = req.params;

    try {
        const result = await pool.query(
            'UPDATE digests SET deleted = true, updated_at = CURRENT_TIMESTAMP WHERE id = $1 RETURNING id',
            [id]
        );

        if (result.rows.length > 0) {
            console.log(`🗑️ Eliminado ID: ${id}`);
            res.json({ success: true, id });
        } else {
            res.status(404).json({ error: 'Digest no encontrado' });
        }
    } catch (err) {
        console.error('❌ Error:', err.message);
        res.status(500).json({ error: err.message });
    }
});

// Iniciar servidor
app.listen(port, '0.0.0.0', () => {
    console.log('='.repeat(50));
    console.log(`✅ Servidor corriendo en http://localhost:${port}`);
    console.log(`📱 Accesible desde cualquier dispositivo`);
    console.log(`🗄️  Base de datos: PostgreSQL`);
    console.log('='.repeat(50));
});