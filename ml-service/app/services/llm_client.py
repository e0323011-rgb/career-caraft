import requests
import logging
import os
import json
from google import genai
from google.genai import types

logger = logging.getLogger(__name__)


class LLMClient:
    """
    Ollama-based LLM client optimized for low-RAM systems.
    Designed for TEXT generation only (NO JSON).
    """

    def __init__(
        self,
        model_name: str = "gemma2:2b",
        base_url: str = None,
    ):
        self.api_key = os.getenv("GEMINI_API_KEY") or os.getenv("GOOGLE_API_KEY")
        self.gemini_client = genai.Client(api_key=self.api_key) if self.api_key else None
        self.model_name = (
            os.getenv("GEMINI_MODEL", "gemini-2.5-flash")
            if self.gemini_client
            else model_name
        )
        self.base_url = (base_url or os.getenv("OLLAMA_BASE_URL", "http://localhost:11434")).rstrip("/")
        self.generate_url = f"{self.base_url}/api/generate"

    # -----------------------------------------------------

    def test_connection(self) -> bool:
        if self.gemini_client:
            return True

        try:
            resp = requests.get(f"{self.base_url}/api/tags", timeout=5)
            if resp.status_code != 200:
                return False
            models = resp.json().get("models", [])
            return any(self.model_name == m.get("name") for m in models)
        except Exception as e:
            logger.error(f"Ollama connection failed: {e}")
            return False

    # -----------------------------------------------------

    def generate_text(
        self,
        prompt: str,
        temperature: float = 0.4,
        max_tokens: int = 600,
    ) -> str:
        """
        Generate plain English text from the LLM.
        NEVER expects JSON.
        """

        if self.gemini_client:
            try:
                response = self.gemini_client.models.generate_content(
                    model=self.model_name,
                    contents=prompt,
                    config=types.GenerateContentConfig(
                        temperature=temperature,
                        max_output_tokens=max_tokens,
                    ),
                )
                return (response.text or "").strip()
            except Exception as e:
                logger.error("Gemini generation failed: %s", e)
                raise RuntimeError("LLM generation failed") from e

        payload = {
            "model": self.model_name,
            "prompt": prompt,
            "stream": False,
            "options": {
                "temperature": temperature,
                "num_predict": max_tokens,
                # Remove stop tokens to let LLM complete thoughts
                "stop": [],
            },
        }

        try:
            resp = requests.post(
                self.generate_url,
                json=payload,
                timeout=120,  # Increased from 60 to 120 seconds
            )
            resp.raise_for_status()

            text = resp.json().get("response", "").strip()
            return text

        except Exception as e:
            logger.error(f"Ollama generation failed: {e}")
            raise RuntimeError("LLM generation failed")

    def generate_json(
        self,
        prompt: str,
        temperature: float = 0.2,
        max_tokens: int = 1400,
    ) -> dict:
        if not self.gemini_client:
            raise RuntimeError("Gemini is not configured")

        try:
            response = self.gemini_client.models.generate_content(
                model=self.model_name,
                contents=prompt,
                config=types.GenerateContentConfig(
                    temperature=temperature,
                    max_output_tokens=max_tokens,
                    response_mime_type="application/json",
                ),
            )
            return json.loads(response.text or "{}")
        except Exception as e:
            logger.error("Gemini JSON generation failed: %s", e)
            raise RuntimeError("AI review generation failed") from e
