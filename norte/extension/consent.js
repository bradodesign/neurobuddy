/**
 * O Firefox pede a sua própria licença antes de uma extensão enviar dados. No Chrome não existe: a resposta é sim.
 * Chamar logo no clique, antes de qualquer outra espera, senão o Firefox recusa a pergunta.
 */
export function mayGather(...kinds) {
  if (!chrome.runtime.getManifest?.().browser_specific_settings) return Promise.resolve(true);
  return chrome.permissions.request({ data_collection: kinds });
}
export const NUMBERS = "technicalAndInteraction", PERSON = "personallyIdentifyingInfo";
