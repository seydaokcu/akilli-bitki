"""Çiko: Akıllı Bitki uygulamasının sohbet asistanı.

LangGraph ile şu akışı kurar:

    hazirla  ->  [gorsel]  ->  yanitla  ->  denetle

* hazirla : Uygulamanın gönderdiği bağlamdan (bitki, son teşhis, sensör nemleri)
            sistem talimatını ve konuşma geçmişini oluşturur.
* gorsel  : Yalnızca fotoğraf eklendiyse çalışır: hastalık modelini (ResNet50 + EfficientNet)
            çalıştırır, sonucu ve görüntüyü Gemini'ye giden son mesaja ekler.
* yanitla : Gemini'ye (LangChain üzerinden) yapılandırılmış çıktı ile sorar;
            yanıt metni, isteğe bağlı adımlar, sensör ipucu ve önerilen eylemler döner.
* denetle : Modelin önerdiği eylemleri doğrular (geçersiz sensör, aralık dışı eşik
            gibi şeyleri atar) ve yanıtı uygulamanın beklediği biçime getirir.

API anahtarı yalnızca ortam değişkeninden okunur (GOOGLE_API_KEY, ai_backend/.env).
Uygulamaya (Flutter) hiçbir anahtar gömülmez.
"""

from __future__ import annotations

import os
from typing import Literal, Optional, TypedDict

from langchain_core.messages import AIMessage, BaseMessage, HumanMessage, SystemMessage
from langgraph.graph import END, START, StateGraph
from pydantic import BaseModel, Field


# ============================================================
# İSTEK / YANIT MODELLERİ
# ============================================================


class ChatTurn(BaseModel):
    role: Literal["user", "assistant"]
    content: str = Field(max_length=4000)


class PlantContext(BaseModel):
    name: str
    latin: Optional[str] = None
    location: Optional[str] = None
    sensor: Optional[int] = None  # 1 ya da 2
    moisture: Optional[float] = None
    threshold: Optional[float] = None
    last_watered: Optional[str] = None
    insights: list[str] = Field(default_factory=list)  # uygulamanın sensör geçmişinden çıkardığı uyarılar
    treatment: Optional[str] = None  # süren tedavi takibi


class DiagnosisContext(BaseModel):
    name: str
    confidence: Optional[float] = None  # yüzde
    date: Optional[str] = None
    description: Optional[str] = None
    cause: Optional[str] = None
    treatment: Optional[str] = None


class ChatContext(BaseModel):
    user_name: Optional[str] = None
    plant: Optional[PlantContext] = None
    diagnosis: Optional[DiagnosisContext] = None
    plants: list[PlantContext] = Field(default_factory=list)


class ChatRequest(BaseModel):
    message: str = Field(min_length=1, max_length=2000)
    history: list[ChatTurn] = Field(default_factory=list)
    context: ChatContext = Field(default_factory=ChatContext)
    # Kullanıcının sohbete eklediği fotoğraf (JPEG, base64). Uygulama 1024 px'e küçültüp yollar.
    image_b64: Optional[str] = Field(default=None, max_length=4_000_000)


class ChatAction(BaseModel):
    """Uygulamanın tek dokunuşla yapabileceği eylem."""

    type: Literal["set_threshold", "remind"]
    label: str = Field(description="Düğme metni, en fazla 3-4 kelime. Örn. 'Eşiği %35 yap'")
    sensor: Optional[int] = Field(default=None, description="set_threshold için sensör numarası (1 ya da 2)")
    value: Optional[int] = Field(default=None, description="set_threshold için yeni eşik yüzdesi (10-90)")
    days: Optional[int] = Field(default=None, description="remind için kaç gün sonra hatırlatılacağı (1-30)")


class FilizReply(BaseModel):
    """Çiko'nun yapılandırılmış yanıtı."""

    reply: str = Field(description="Kısa, sıcak, Türkçe yanıt. Adım listesi varsa yalnızca giriş cümlesi.")
    steps: list[str] = Field(default_factory=list, description="Gerekiyorsa en fazla 4 kısa, uygulanabilir adım.")
    tip: Optional[str] = Field(default=None, description="Sensör verisine dayanan tek cümlelik ipucu; sensör yoksa boş.")
    actions: list[ChatAction] = Field(default_factory=list, description="En fazla 2 eylem önerisi.")


class ImageAnalysis(BaseModel):
    """Fotoğraf için hastalık modelinin (ResNet50 + EfficientNet) sonucu."""

    cls: str
    confidence: float
    top: list[tuple[str, float]] = Field(default_factory=list)


class ChatResponse(FilizReply):
    model: str
    analysis: Optional[ImageAnalysis] = None


# ============================================================
# LANGGRAPH DURUMU
# ============================================================


class FilizState(TypedDict, total=False):
    request: ChatRequest
    messages: list[BaseMessage]
    draft: FilizReply
    analysis: Optional[ImageAnalysis]
    response: ChatResponse


MODEL_NAME = os.getenv("GEMINI_MODEL", "gemini-3.5-flash")
MAX_HISTORY = 12


class MissingApiKey(RuntimeError):
    pass


def _system_prompt(ctx: ChatContext) -> str:
    lines = [
        "Sen 'Çiko'sun: Akıllı Bitki uygulamasının sevimli, bilgili bitki bakım asistanı.",
        "Kurallar:",
        "- Her zaman Türkçe, samimi ve kısa yanıt ver (en fazla 4-5 cümle ya da kısa adımlar).",
        "- Konuşma geçmişi varsa tekrar selam verme ve kullanıcının adıyla başlama; doğrudan cevaba geç.",
        "- Yapay zekâ teşhisi kesin değildir; gerektiğinde bunu nazikçe hatırlat, emin değilsen uzmana yönlendir.",
        "- Yalnızca bitki bakımı, bitki hastalıkları, sulama ve uygulamanın özellikleri hakkında konuş;",
        "  konu dışı isteklerde kibarca bitkilere geri dön.",
        "- İnsan ya da evcil hayvan sağlığına dair tıbbi tavsiye verme; zehirlilik sorulursa veterinere/hekime yönlendir.",
        "- Kimyasal ilaç önerirken etiketine uyulmasını ve eldiven kullanılmasını söyle.",
        "- Eylem önerileri: Sensörlü bir bitkide eşik değişikliği mantıklıysa 'set_threshold' (10-90 arası),",
        "  takip gerekiyorsa 'remind' öner. Gereksizse eylem önerme.",
        "- 'tip' alanını yalnızca sensör nemi bilindiğinde, o veriye dayanarak doldur.",
        "- Kullanıcı fotoğraf gönderdiyse önce fotoğrafta ne gördüğünü bir cümleyle söyle. Hastalık modeli sonucu",
        "  verilmişse onu kullan; kendi gözleminle çelişirse bunu dürüstçe belirt. Fotoğrafta bitki yoksa söyle.",
        "- Bitkinin 'uyarılar' satırı uygulamanın sensör geçmişinden hesapladığı tahminlerdir; soruyla ilgiliyse kullan.",
        "",
        "Uygulama bağlamı:",
    ]
    if ctx.user_name:
        lines.append(f"- Kullanıcının adı: {ctx.user_name}")
    if ctx.plant:
        p = ctx.plant
        parts = [p.name]
        if p.latin:
            parts.append(f"({p.latin})")
        if p.location:
            parts.append(f"konum: {p.location}")
        if p.sensor:
            parts.append(f"Sensör {p.sensor}")
        if p.moisture is not None:
            parts.append(f"toprak nemi %{round(p.moisture)}")
        if p.threshold is not None:
            parts.append(f"sulama eşiği %{round(p.threshold)}")
        if p.last_watered:
            parts.append(f"son sulama: {p.last_watered}")
        if p.treatment:
            parts.append(f"tedavi: {p.treatment}")
        lines.append("- Konuşulan bitki: " + ", ".join(parts))
        if p.insights:
            lines.append("  Uyarılar: " + " | ".join(p.insights[:4]))
    if ctx.diagnosis:
        d = ctx.diagnosis
        conf = f" (%{round(d.confidence)} güven)" if d.confidence is not None else ""
        lines.append(f"- Son hastalık analizi: {d.name}{conf}" + (f", tarih: {d.date}" if d.date else ""))
        if d.description:
            lines.append(f"  Açıklama: {d.description}")
        if d.cause:
            lines.append(f"  Olası neden: {d.cause}")
        if d.treatment:
            lines.append(f"  Uygulamanın önerdiği bakım: {d.treatment}")
    if ctx.plants:
        others = []
        for p in ctx.plants[:8]:
            s = p.name
            if p.sensor:
                s += f" (Sensör {p.sensor}"
                s += f", nem %{round(p.moisture)})" if p.moisture is not None else ")"
            if p.location:
                s += f" · {p.location}"
            others.append(s)
        lines.append("- Kullanıcının bitkileri: " + "; ".join(others))
    if len(lines) and lines[-1] == "Uygulama bağlamı:":
        lines.append("- Bağlam yok; genel bitki bakımı sorusu.")
    return "\n".join(lines)


# ============================================================
# DÜĞÜMLER
# ============================================================


def hazirla(state: FilizState) -> FilizState:
    req = state["request"]
    messages: list[BaseMessage] = [SystemMessage(content=_system_prompt(req.context))]
    for turn in req.history[-MAX_HISTORY:]:
        messages.append(HumanMessage(content=turn.content) if turn.role == "user" else AIMessage(content=turn.content))
    messages.append(HumanMessage(content=req.message))
    return {"messages": messages}


FALLBACK_MODELS = [m.strip() for m in os.getenv("GEMINI_FALLBACK_MODELS", "gemini-3-flash-preview,gemini-3.1-flash-lite").split(",") if m.strip()]

_llms: list | None = None
_llms_key: str | None = None  # _llms hangi anahtarla kuruldu (anahtar değişince yeniden kurulur)


def _run_disease_model(image_bytes: bytes) -> Optional[ImageAnalysis]:
    """Hastalık modelini çalıştırır; torch kurulu değilse ya da hata olursa None."""
    import tempfile

    try:
        from disease_predict import predict_disease_image
    except Exception:  # noqa: BLE001 - model kütüphaneleri isteğe bağlı
        return None
    with tempfile.NamedTemporaryFile(suffix=".jpg", delete=False) as f:
        f.write(image_bytes)
        path = f.name
    try:
        r = predict_disease_image(path)
        return ImageAnalysis(
            cls=r["class"],
            confidence=float(r["confidence"]),
            top=[(t["class"], float(t["confidence"])) for t in r.get("top5", [])[:3]],
        )
    except Exception:  # noqa: BLE001
        return None
    finally:
        os.unlink(path)


def gorsel(state: FilizState) -> FilizState:
    """Fotoğraf varsa: hastalık modelini çalıştırır, sonucu ve görüntüyü son mesaja ekler."""
    import base64

    req = state["request"]
    raw = req.image_b64 or ""
    if raw.startswith("data:"):
        raw = raw.split(",", 1)[-1]
    try:
        image = base64.b64decode(raw, validate=True)
    except Exception:  # noqa: BLE001
        return {"analysis": None}
    analysis = _run_disease_model(image)
    note = "Kullanıcı bir fotoğraf ekledi."
    if analysis:
        others = ", ".join(f"{c} %{v:.0f}" for c, v in analysis.top[1:])
        note += f" Hastalık modeli sonucu: {analysis.cls} (%{analysis.confidence:.0f})" + (f"; diğer olasılıklar: {others}." if others else ".")
    else:
        note += " Hastalık modeli bu sunucuda çalışmıyor; yalnızca görüntüye bakarak yorumla ve kesin teşhis için uygulamadaki Hastalık analizini öner."
    messages = list(state["messages"])
    messages[-1] = HumanMessage(content=[
        {"type": "text", "text": f"{req.message}\n\n[{note}]"},
        {"type": "image_url", "image_url": f"data:image/jpeg;base64,{raw}"},
    ])
    return {"messages": messages, "analysis": analysis}


def _models() -> list:
    """Asıl model + yedek model. Asıl model yoğunsa (503/504) yedeğe geçilir."""
    global _llms, _llms_key
    key = (os.getenv("GOOGLE_API_KEY") or "").strip()
    if not key or key.startswith("buraya-"):
        raise MissingApiKey("GOOGLE_API_KEY tanımlı değil (ai_backend/.env)")
    # .env sunucu açıkken değiştirilirse eski (geçersiz) anahtarla kurulmuş modeller kullanılmasın.
    if _llms is None or _llms_key != key:
        from langchain_google_genai import ChatGoogleGenerativeAI

        names = [MODEL_NAME] + [m for m in FALLBACK_MODELS if m != MODEL_NAME]
        _llms = [ChatGoogleGenerativeAI(model=n, google_api_key=key, temperature=0.4, max_retries=0, timeout=30) for n in names]
        _llms_key = key
    return _llms


def is_invalid_api_key(exc: Exception) -> bool:
    """Gemini anahtarı geçersiz/yetkisiz olduğunda dönen hatayı tanır."""
    text = str(exc)
    return any(s in text for s in ("API_KEY_INVALID", "API key not valid", "PERMISSION_DENIED", "API key expired"))


def _retryable(exc: Exception) -> bool:
    text = str(exc)
    return any(code in text for code in ("503", "504", "UNAVAILABLE", "DEADLINE_EXCEEDED", "429", "RESOURCE_EXHAUSTED"))


def yanitla(state: FilizState) -> FilizState:
    last: Exception | None = None
    for llm in _models():
        try:
            draft = llm.with_structured_output(FilizReply, method="json_schema").invoke(state["messages"])
            break
        except Exception as exc:  # noqa: BLE001 - yalnız geçici hatalarda yedeğe geçilir
            if not _retryable(exc):
                raise
            last = exc
    else:
        raise last  # type: ignore[misc]
    if draft is None:
        draft = FilizReply(reply="Şu an yanıt üretemedim, birazdan tekrar sorar mısın?")
    return {"draft": draft}


def denetle(state: FilizState) -> FilizState:
    req = state["request"]
    draft = state["draft"]
    sensors = {p.sensor for p in [req.context.plant, *req.context.plants] if p and p.sensor in (1, 2)}

    actions: list[ChatAction] = []
    for a in draft.actions:
        if a.type == "set_threshold":
            if a.sensor in sensors and a.value is not None and 10 <= a.value <= 90:
                actions.append(a)
        elif a.type == "remind":
            if a.days is not None and 1 <= a.days <= 30:
                actions.append(a)
        if len(actions) == 2:
            break

    tip = draft.tip if (draft.tip and sensors) else None
    response = ChatResponse(
        reply=draft.reply.strip() or "Buradayım, bitkinle ilgili ne sormak istersin?",
        steps=[s.strip() for s in draft.steps if s.strip()][:4],
        tip=tip,
        actions=actions,
        model=MODEL_NAME,
        analysis=state.get("analysis"),
    )
    return {"response": response}


def _build_graph():
    g = StateGraph(FilizState)
    g.add_node("hazirla", hazirla)
    g.add_node("gorsel", gorsel)
    g.add_node("yanitla", yanitla)
    g.add_node("denetle", denetle)
    g.add_edge(START, "hazirla")
    # Fotoğraf varsa önce görsel analiz düğümü çalışır.
    g.add_conditional_edges("hazirla", lambda s: "gorsel" if s["request"].image_b64 else "yanitla", ["gorsel", "yanitla"])
    g.add_edge("gorsel", "yanitla")
    g.add_edge("yanitla", "denetle")
    g.add_edge("denetle", END)
    return g.compile()


GRAPH = _build_graph()


def chat(request: ChatRequest) -> ChatResponse:
    result = GRAPH.invoke({"request": request})
    return result["response"]
