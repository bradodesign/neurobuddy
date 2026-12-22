/**
 * "Personalise your avatar": trocar a senhora da bússola por um desenho da própria pessoa.
 * 1) a pessoa escolhe uma foto e, com consentimento, envia-a à UX Messy; 2) recebe o desenho por email; 3) junta-o aqui.
 * É a única coisa que o Norte envia, e só ao carregar em "Send photo". O desenho fica neste browser.
 */
export const AVATAR_API = "https://uxmessy.com/api/avatar";
export const EMAIL = /^[^\s@<>"(),;:\\]+@[^\s@<>"(),;:\\]+\.[^\s@<>"(),;:\\]+$/;

/** Código ao acaso, um por pedido e só criado ao enviar. Junta o desenho ao pedido sem dizer quem é a pessoa. Sem letras que se confundem. */
export function newCode() {
  const abc = "ABCDEFGHJKMNPQRSTVWXYZ23456789", n = [];
  while (n.length < 12) for (const b of crypto.getRandomValues(new Uint8Array(24))) if (b < 240 && n.length < 12) n.push(abc[b % 30]);
  return n.join("").replace(/(.{4})(?=.)/g, "$1-");
}

/** O que falta para poder enviar, ou null se está tudo. */
export function missing({ photo, email, self, consent }) {
  if (!photo) return "Add a photo first.";
  if (!EMAIL.test(email)) return "Add your email, so we can send you the drawing.";
  if (!self || !consent) return "Tick both boxes to send the photo.";
  return null;
}

/** Redesenha a imagem mais pequena. Também deixa para trás os dados escondidos da foto, como o local. */
async function shrink(file, max, type, quality) {
  const img = await createImageBitmap(file), k = Math.min(1, max / Math.max(img.width, img.height));
  const c = Object.assign(document.createElement("canvas"), { width: Math.round(img.width * k), height: Math.round(img.height * k) });
  const x = c.getContext("2d");
  if (type === "image/jpeg") { x.fillStyle = "#fff"; x.fillRect(0, 0, c.width, c.height); }
  x.drawImage(img, 0, 0, c.width, c.height);
  return new Promise((ok, no) => c.toBlob((b) => (b ? ok(b) : no(new Error("image"))), type, quality));
}
const asUrl = (blob) => new Promise((ok, no) => { const r = new FileReader(); r.onload = () => ok(r.result); r.onerror = no; r.readAsDataURL(blob); });

/** Liga o painel. onChange(url ou null) muda o desenho na página. */
export function setupAvatar(onChange) {
  const $ = (id) => document.getElementById(id), box = $("avatar"), drop = $("drop"), say = (t) => { $("avatarOk").textContent = t; };
  let photo = null;
  const setPhoto = (blob) => {
    if ($("photoView").src) URL.revokeObjectURL($("photoView").src);
    photo = blob; drop.classList.toggle("has", !!blob);
    if (blob) $("photoView").src = URL.createObjectURL(blob); else $("photoView").removeAttribute("src");
    $("dropText").textContent = blob ? "Change photo" : "Drop a photo of you here, or choose one";
  };
  const take = async (file) => {
    if (!file) return;
    try { setPhoto(await shrink(file, 1100, "image/jpeg", 0.85)); say("Photo added. Nothing has been sent yet."); }
    catch { say("This file did not open as a photo. Try a JPG or PNG."); }
  };
  const showCode = (code) => { $("avatarCode").hidden = !code; $("avatarCodeText").textContent = code ?? ""; };
  chrome.storage.local.get(["avatarCode"]).then((s) => showCode(s.avatarCode));
  $("photo").addEventListener("change", (e) => { take(e.target.files[0]); e.target.value = ""; });
  for (const t of ["dragenter", "dragover"]) drop.addEventListener(t, (e) => { e.preventDefault(); drop.classList.add("over"); });
  for (const t of ["dragleave", "drop"]) drop.addEventListener(t, () => drop.classList.remove("over"));
  drop.addEventListener("drop", (e) => { e.preventDefault(); take(e.dataTransfer.files[0]); });
  // largar ao lado não deve abrir a foto no separador
  for (const t of ["dragover", "drop"]) box.addEventListener(t, (e) => e.preventDefault());

  $("avatarSend").addEventListener("click", async () => {
    const v = { photo, email: $("avatarEmail").value.trim(), self: $("isMe").checked, consent: $("agree").checked }, gap = missing(v);
    if (gap) return say(gap);
    const body = new FormData(), code = newCode();
    body.set("code", code);
    body.set("email", v.email); body.set("self", "yes"); body.set("consent", "yes"); body.set("photo", photo, "photo.jpg");
    $("avatarSend").disabled = true; say("Sending…");
    try {
      const r = await fetch(AVATAR_API, { method: "POST", body, credentials: "omit", referrerPolicy: "no-referrer" });
      if (!r.ok) throw new Error(r.status);
      setPhoto(null); $("isMe").checked = $("agree").checked = false;
      await chrome.storage.local.set({ avatarCode: code }); showCode(code);
      say("Sent. We will email you the drawing. Then add it below.");
    } catch { say("The photo was not sent. It is still here, so you can try again later."); }
    $("avatarSend").disabled = false;
  });

  $("drawing").addEventListener("change", async (e) => {
    const file = e.target.files[0]; e.target.value = "";
    if (!file) return;
    try {
      const url = await asUrl(await shrink(file, 800, "image/webp", 0.9));
      await chrome.storage.local.set({ avatar: url }); onChange(url); $("avatarReset").hidden = false; say("Your drawing is in place. It stays in this browser.");
    } catch { say("This file did not open as a picture. Try the PNG we sent you."); }
  });
  $("avatarReset").addEventListener("click", async () => {
    await chrome.storage.local.remove("avatar"); onChange(null); $("avatarReset").hidden = true; say("The first drawing is back.");
  });
  $("avatarClose").addEventListener("click", () => box.close());
  box.addEventListener("click", (e) => { if (e.target === box) box.close(); });
  box.addEventListener("close", () => say(""));
  return { open: (has) => { $("avatarReset").hidden = !has; box.showModal(); } };
}
