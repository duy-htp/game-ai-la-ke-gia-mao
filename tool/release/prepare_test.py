"""Written, NOT RUN. Execute in M20 with unittest discovery for this directory."""
import unittest
from prepare import validate
class ReleaseConfigTest(unittest.TestCase):
    def test_development_denied(self):
        with self.assertRaises(ValueError): validate({'APP_ENV':'development'})
    def test_missing_production_fields_denied(self):
        with self.assertRaises(ValueError): validate({'APP_ENV':'production'})
    def test_placeholder_public_backend_denied(self):
        with self.assertRaises(ValueError): validate({'APP_ENV':'production','SUPABASE_URL':'https://YOUR_PROJECT_REF.supabase.co'})
