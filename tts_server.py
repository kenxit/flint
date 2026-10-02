import json
from http.server import BaseHTTPRequestHandler, HTTPServer

from kokoro_mlx import KokoroTTS


HOST = "127.0.0.1"
PORT = 8765

VOICE = "bm_fable"
SPEED = 1.18


print("JARVIS TTS: loading Kokoro...")

tts = KokoroTTS.from_pretrained()

print("JARVIS TTS: Kokoro ready")


def prepare_for_speech(text: str) -> str:
    replacements = {
        "JARVIS": "Jar-viss",
        "Jarvis": "Jar-viss",
        "jarvis": "Jar-viss",
    }

    for old, new in replacements.items():
        text = text.replace(old, new)

    return text


class TTSHandler(BaseHTTPRequestHandler):

    def do_POST(self):

        if self.path != "/speak":
            self.send_response(404)
            self.end_headers()
            return

        try:
            length = int(
                self.headers.get(
                    "Content-Length",
                    0
                )
            )

            raw_body = self.rfile.read(length)

            body = json.loads(
                raw_body.decode("utf-8")
            )

            text = str(
                body.get(
                    "text",
                    ""
                )
            ).strip()

            if not text:
                self.send_response(400)
                self.end_headers()
                return

            spoken_text = prepare_for_speech(
                text
            )

            print(
                "JARVIS TTS:",
                spoken_text
            )

            tts.speak(
                spoken_text,
                voice=VOICE,
                speed=SPEED
            )

            response = json.dumps(
                {
                    "ok": True
                }
            ).encode("utf-8")

            self.send_response(200)

            self.send_header(
                "Content-Type",
                "application/json"
            )

            self.send_header(
                "Content-Length",
                str(len(response))
            )

            self.end_headers()

            self.wfile.write(
                response
            )

        except Exception as error:

            print(
                "JARVIS TTS ERROR:",
                error
            )

            response = json.dumps(
                {
                    "ok": False,
                    "error": str(error)
                }
            ).encode("utf-8")

            self.send_response(500)

            self.send_header(
                "Content-Type",
                "application/json"
            )

            self.send_header(
                "Content-Length",
                str(len(response))
            )

            self.end_headers()

            self.wfile.write(
                response
            )

    def log_message(
        self,
        format,
        *args
    ):
        return


server = HTTPServer(
    (HOST, PORT),
    TTSHandler
)

print(
    f"JARVIS TTS: listening on http://{HOST}:{PORT}"
)

try:
    server.serve_forever()

except KeyboardInterrupt:

    print(
        "\nJARVIS TTS: shutting down"
    )

    server.server_close()