import client from '../../packages/typescript-axios/dist/index.js';

async function main(): Promise<void> {
  const census = new client.CensusApi();
  const { data } = await census.getRecords(
    {
      serviceId: process.env.CENSUS_SERVICE_ID ?? 'example',
      namespace: 'ps2:v2',
      collection: 'faction',
      filters: { faction_id: '1' },
      cLimit: 1,
      cShow: 'faction_id,name',
    },
    { timeout: 10_000 },
  );
  const rows: unknown = data.faction_list;

  if (!Array.isArray(rows) || rows.length !== 1 || String(rows[0]?.faction_id) !== '1') {
    throw new Error('Census did not return the requested faction.');
  }
  console.log(JSON.stringify(rows[0], null, 2));
}

main().catch((error: unknown) => {
  console.error(error instanceof Error ? `Census example failed (${error.name}).` : 'Census example failed.');
  process.exitCode = 1;
});
