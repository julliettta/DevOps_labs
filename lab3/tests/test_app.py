import importlib
import unittest
from unittest.mock import patch, MagicMock


class NotesTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        # Import initializes the database; mock only this unit-test dependency.
        with patch('psycopg2.connect'):
            cls.module = importlib.import_module('app')
        cls.client = cls.module.app.test_client()

    def test_health(self):
        response = self.client.get('/health')
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json, {'status': 'ok'})

    def test_read_notes(self):
        conn = MagicMock()
        conn.cursor.return_value.fetchall.return_value = [(1, 'test note')]
        with patch.object(self.module, 'get_conn', return_value=conn):
            response = self.client.get('/notes')
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json['notes'], [{'id': 1, 'text': 'test note'}])

    def test_write_note(self):
        conn = MagicMock()
        with patch.object(self.module, 'get_conn', return_value=conn):
            response = self.client.post('/notes', json={'text': 'test note'})
        self.assertEqual(response.status_code, 201)
        conn.cursor.return_value.execute.assert_called_once_with(
            'INSERT INTO notes (text) VALUES (%s)', ('test note',))
        conn.commit.assert_called_once()
