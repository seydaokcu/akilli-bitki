"""Çiko sohbet akışının testi (Gemini'ye gitmeden, sahte modelle).

Çalıştırma:  .venv\\Scripts\\python -m pytest -q test_filiz_chat.py
"""

import filiz_chat
from filiz_chat import ChatAction, ChatRequest, FilizReply


class _FakeStructured:
    def __init__(self, reply, seen):
        self.reply = reply
        self.seen = seen

    def invoke(self, messages):
        self.seen.extend(messages)
        return self.reply


class _FakeModel:
    def __init__(self, reply):
        self.reply = reply
        self.seen = []

    def with_structured_output(self, schema, **kw):
        assert schema is FilizReply
        return _FakeStructured(self.reply, self.seen)


def _request(**ctx):
    return ChatRequest.model_validate({
        "message": "Nasıl tedavi ederim?",
        "history": [{"role": "assistant", "content": "Merhaba!"}],
        "context": {
            "user_name": "Erdem",
            "plant": {"name": "Aloe Vera", "sensor": 2, "moisture": 38, "threshold": 40},
            "diagnosis": {"name": "Yaprak Lekesi", "confidence": 81, "treatment": "Lekeli yaprakları kes."},
            **ctx,
        },
    })


def test_graph_builds_prompt_and_filters_actions(monkeypatch):
    fake = _FakeModel(FilizReply(
        reply="3 adımda halledelim:",
        steps=["Lekeli yaprakları kes.", " ", "Yaprakları ıslatma."],
        tip="Sensör 2 nemi %38.",
        actions=[
            ChatAction(type="set_threshold", label="Eşiği %35 yap", sensor=2, value=35),
            ChatAction(type="set_threshold", label="Sensör 1", sensor=1, value=35),  # bağlamda yok -> atılır
            ChatAction(type="remind", label="7 gün hatırlat", days=7),
        ],
    ))
    monkeypatch.setattr(filiz_chat, "_models", lambda: [fake])

    res = filiz_chat.chat(_request())

    system = fake.seen[0].content
    assert "Aloe Vera" in system and "Yaprak Lekesi" in system and "%38" in system
    assert fake.seen[-1].content == "Nasıl tedavi ederim?"
    assert res.steps == ["Lekeli yaprakları kes.", "Yaprakları ıslatma."]
    assert [a.label for a in res.actions] == ["Eşiği %35 yap", "7 gün hatırlat"]
    assert res.tip == "Sensör 2 nemi %38."


def test_tip_and_threshold_dropped_without_sensor(monkeypatch):
    fake = _FakeModel(FilizReply(
        reply="Haftada bir sula.",
        tip="Nem düşük.",
        actions=[ChatAction(type="set_threshold", label="Eşik", sensor=2, value=95)],
    ))
    monkeypatch.setattr(filiz_chat, "_models", lambda: [fake])

    req = ChatRequest.model_validate({"message": "Ne sıklıkla sulamalıyım?"})
    res = filiz_chat.chat(req)

    assert res.tip is None
    assert res.actions == []
    assert "Bağlam yok" in fake.seen[0].content


def test_missing_key(monkeypatch):
    monkeypatch.delenv("GOOGLE_API_KEY", raising=False)
    monkeypatch.setattr(filiz_chat, "_llms", None)
    try:
        filiz_chat.chat(_request())
    except filiz_chat.MissingApiKey:
        return
    raise AssertionError("MissingApiKey bekleniyordu")


def test_falls_back_when_busy(monkeypatch):
    class _Busy:
        def with_structured_output(self, schema, **kw):
            return self

        def invoke(self, messages):
            raise RuntimeError("503 UNAVAILABLE high demand")

    ok = _FakeModel(FilizReply(reply="Yedek modelden merhaba."))
    monkeypatch.setattr(filiz_chat, "_models", lambda: [_Busy(), ok])
    assert filiz_chat.chat(_request()).reply == "Yedek modelden merhaba."



def test_photo_goes_through_vision_node(monkeypatch):
    import base64

    fake = _FakeModel(FilizReply(reply="Fotoğrafta lekeli bir aloe yaprağı görüyorum."))
    monkeypatch.setattr(filiz_chat, "_models", lambda: [fake])
    monkeypatch.setattr(filiz_chat, "_run_disease_model", lambda b: filiz_chat.ImageAnalysis(cls="Aloe_LeafSpot", confidence=81.2, top=[("Aloe_LeafSpot", 81.2), ("Aloe_Rust", 9.0)]))

    req = ChatRequest.model_validate({"message": "Bu ne?", "image_b64": base64.b64encode(b"\xff\xd8sahte").decode()})
    res = filiz_chat.chat(req)

    last = fake.seen[-1].content
    assert isinstance(last, list) and last[1]["type"] == "image_url"
    assert "Aloe_LeafSpot (%81)" in last[0]["text"] and "Aloe_Rust %9" in last[0]["text"]
    assert res.analysis.cls == "Aloe_LeafSpot"


def test_without_photo_skips_vision(monkeypatch):
    fake = _FakeModel(FilizReply(reply="Merhaba"))
    monkeypatch.setattr(filiz_chat, "_models", lambda: [fake])
    called = []
    monkeypatch.setattr(filiz_chat, "_run_disease_model", lambda b: called.append(1))
    res = filiz_chat.chat(ChatRequest.model_validate({"message": "Selam"}))
    assert called == [] and res.analysis is None and isinstance(fake.seen[-1].content, str)
