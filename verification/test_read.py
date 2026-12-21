"""Check read-only behavior through the packaged Python public interface."""

import os
import unittest

from blackclaw_census import ApiClient, Configuration
from blackclaw_census.exceptions import ApiException
from blackclaw_census.read import CensusClient, CensusError, Eq2Client


class CensusReads(unittest.TestCase):
    def test_public_behavior(self) -> None:
        config = Configuration(host=os.environ["CENSUS_BASE_URL"])
        with ApiClient(config) as transport:
            census = CensusClient("example", transport)
            eq2 = Eq2Client("example", transport)
            inventory = census.discover("future:v3")
            self.assertEqual(inventory["datatype_list"][0]["name"], "future.collection")
            self.assertEqual(inventory["upstream_extension"]["inventory_revision"], 9007199254740999)

            reply = census.query("future:v3", "future.collection", [("level", "]10"), ("level", "[50")])
            record = reply["future.collection_list"][0]
            self.assertEqual(record["id"], 9007199254740993)
            self.assertEqual(record["children"][0]["id"], 9007199254740997)
            self.assertIn("optional", record)
            self.assertIsNone(record["optional"])
            self.assertNotIn("absent", record)
            self.assertEqual(record["joined"]["sources"], ("one", "two"))
            with self.assertRaises(TypeError):
                record["children"][0]["id"] = 1

            character = eq2.character("9007199254740993")
            self.assertEqual(character.id, "9007199254740993")
            self.assertEqual(character.name, "Fixture")
            self.assertEqual(character.level, 125)
            self.assertNotIn("type", eq2.character("omitted").raw)
            self.assertIsNone(eq2.character("null").raw["type"]["level"])
            self.assertIsNone(eq2.character("missing"))
            self.assertIsNone(census.count("future:v3", "map"))
            self.assertEqual(census.count("future:v3", "future.collection"), 1)
            self.assertEqual(census.character("dcuo:v1", character.id).level, 30)
            self.assertEqual(census.tournament(character.id).description, "Fixture tournament")

            with self.assertRaises(CensusError):
                census.discover("upstream-error")
            with self.assertRaises(ApiException):
                census.discover("unavailable")


if __name__ == "__main__":
    unittest.main()
