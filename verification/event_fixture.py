"""Serve a scoped PlanetSide event stream over a loopback fixture socket."""

import argparse
import json

from fixture_server import FIXTURES
from websockets.sync.server import serve


def send_frames(connection) -> None:
    """Acknowledge the expected subscription and replay the exact event."""
    connection.send(json.dumps({"type": "connectionStateChanged", "connected": True}))
    request = json.loads(connection.recv(timeout=5))
    if (
        request.get("service") != "event"
        or request.get("action") != "subscribe"
        or request.get("characters") != ["9007199254740997"]
        or request.get("eventNames") != ["PlayerLogin"]
    ):
        connection.close(1008, "Unexpected fixture subscription")
        return
    connection.send(json.dumps({"subscription": request}))
    connection.send(json.dumps(FIXTURES["stream_event"]))
    for _frame in connection:
        pass


def main() -> None:
    """Start the test-only fixture and print its private endpoint."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, default=0)
    args = parser.parse_args()
    with serve(send_frames, "127.0.0.1", args.port) as server:
        print(f"ws://127.0.0.1:{server.socket.getsockname()[1]}", flush=True)
        server.serve_forever()


if __name__ == "__main__":
    main()
