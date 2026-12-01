// Italy's regions and the registries' city names, shared by the assistant, the trial map and the treatment.

/** Kilometres between two points, along the Earth's surface. */
export function distanceKm(latitude1, longitude1, latitude2, longitude2, rounded = true) {
  const radians = Math.PI / 180;
  const h =
    Math.sin(((latitude2 - latitude1) * radians) / 2) ** 2 +
    Math.cos(latitude1 * radians) * Math.cos(latitude2 * radians) * Math.sin(((longitude2 - longitude1) * radians) / 2) ** 2;
  const kilometres = 2 * 6371 * Math.asin(Math.min(1, Math.sqrt(h)));
  return rounded ? Math.round(kilometres) : kilometres;
}

/** The registry writes Italian towns in English, «Naples» for «Napoli». */
export const italianCities = {
  Naples: 'Napoli', Rome: 'Roma', Milan: 'Milano', Turin: 'Torino', Florence: 'Firenze', Genoa: 'Genova', Padua: 'Padova',
  Venice: 'Venezia', Mantua: 'Mantova', Syracuse: 'Siracusa', Munich: 'Monaco di Baviera', London: 'Londra',
};

export const regions = [
  ['Abruzzo', ['abruzzo', 'l aquila', 'pescara', 'chieti', 'teramo'], 42.3498, 13.3995],
  ['Basilicata', ['basilicata', 'potenza', 'matera'], 40.6404, 15.8056],
  ['Calabria', ['calabria', 'catanzaro', 'reggio calabria', 'cosenza'], 38.9098, 16.5877],
  ['Campania', ['campania', 'napoli', 'salerno', 'caserta', 'avellino', 'benevento'], 40.8518, 14.2681],
  ['Emilia-Romagna', ['emilia', 'romagna', 'bologna', 'modena', 'parma'], 44.4949, 11.3426],
  ['Friuli-Venezia Giulia', ['friuli', 'trieste', 'udine'], 45.6495, 13.7768],
  ['Lazio', ['lazio', 'roma'], 41.9028, 12.4964],
  ['Liguria', ['liguria', 'genova'], 44.4056, 8.9463],
  ['Lombardia', ['lombardia', 'milano', 'bergamo', 'brescia', 'pavia'], 45.4642, 9.19],
  ['Marche', ['marche', 'ancona'], 43.6158, 13.5189],
  ['Molise', ['molise', 'campobasso'], 41.5603, 14.6627],
  ['Piemonte', ['piemonte', 'torino'], 45.0703, 7.6869],
  ['Puglia', ['puglia', 'bari', 'lecce', 'foggia', 'taranto'], 41.1171, 16.8719],
  ['Sardegna', ['sardegna', 'cagliari', 'sassari'], 39.2238, 9.1217],
  ['Sicilia', ['sicilia', 'palermo', 'catania', 'messina'], 38.1157, 13.3615],
  ['Toscana', ['toscana', 'firenze', 'pisa', 'siena'], 43.7696, 11.2558],
  ['Trentino-Alto Adige', ['trentino', 'alto adige', 'trento', 'bolzano'], 46.0748, 11.1217],
  ['Umbria', ['umbria', 'perugia'], 43.1107, 12.3908],
  ["Valle d'Aosta", ['valle d aosta', 'aosta'], 45.7375, 7.3154],
  ['Veneto', ['veneto', 'venezia', 'verona', 'padova'], 45.4408, 12.3155],
].map(([name, aliases, latitude, longitude]) => ({ name, aliases, latitude, longitude }));

export const regionNamed = (name) => regions.find((region) => region.name === name) ?? null;

export const regionIn = (normalized) =>
  regions.find((region) => region.aliases.some((alias) => new RegExp(`\\b${alias}\\b`).test(normalized))) ?? null;
