/** Código ao acaso, um por pedido e só criado ao enviar. Junta o desenho ao pedido sem dizer quem é a pessoa. Sem letras que se confundem. */
export function newCode() {
  const abc = "ABCDEFGHJKMNPQRSTVWXYZ23456789", n = [];
  while (n.length < 12) for (const b of crypto.getRandomValues(new Uint8Array(24))) if (b < 240 && n.length < 12) n.push(abc[b % 30]);
  return n.join("").replace(/(.{4})(?=.)/g, "$1-");
}
