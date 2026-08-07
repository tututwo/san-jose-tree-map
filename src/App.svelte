<script lang="ts">
  import ThreeScene from './lib/ThreeScene.svelte'
</script>

<svelte:head>
  <title>San Jose Street Tree Metaballs</title>
  <meta
    name="description"
    content="An interactive metaball map of San Jose street trees aggregated into a 150 meter grid."
  />
</svelte:head>

<main>
  <header>
    <p class="eyebrow">150 m grid · median canopy diameter</p>
    <h1>San Jose Street Tree Metaballs</h1>
    <p class="intro">
      Nearby tree cells flow together into a shared field. Color represents median canopy diameter;
      the muted grid points are cells with no recorded trees.
    </p>
  </header>

  <ThreeScene />
</main>
