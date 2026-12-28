import unittest
from pathlib import Path
from inventory import collect, from_fixture, normalize

class InventoryTests(unittest.TestCase):
    def test_fixture_excludes_master_and_flags_public_access(self):
        rows = from_fixture(Path(__file__).with_name("sample.json"))
        self.assertEqual(len(rows), 2)
        self.assertEqual({r["network_review"] for r in rows},
                         {"PUBLIC_ACCESS_DISABLED", "REVIEW_PUBLIC_ACCESS"})
        self.assertNotIn("master", [r["database"] for r in rows])

    def test_uses_read_only_list_commands_with_explicit_subscription(self):
        calls = []
        def runner(args):
            calls.append(args)
            if args[:3] == ["sql", "server", "list"]:
                return [{"name": "example", "resourceGroup": "rg-test"}]
            return [{"name": "app", "sku": {"name": "Basic"}}]
        rows = collect("test-subscription", runner)
        self.assertEqual(len(rows), 1)
        self.assertEqual(calls, [
            ["sql", "server", "list", "--subscription", "test-subscription"],
            ["sql", "db", "list", "--resource-group", "rg-test", "--server",
             "example", "--subscription", "test-subscription"],
        ])

    def test_unknown_network_configuration_is_flagged(self):
        row = normalize({"name": "demo", "resourceGroup": "rg"}, {"name": "db"})
        self.assertEqual(row["network_review"], "REVIEW_UNKNOWN")
        self.assertIsNone(row["sku"])

if __name__ == "__main__":
    unittest.main()
