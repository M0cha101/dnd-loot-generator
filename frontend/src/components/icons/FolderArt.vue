<template>
  <!-- An open folder with two item cards sliding in; used on the Saved page's empty states -->
  <div class="folder-art" aria-hidden="true">
    <span class="card back" />
    <span class="card front">
      <span class="pill" />
      <span class="line" />
      <span class="line short" />
    </span>
    <svg class="folder" width="120" height="58" viewBox="0 0 120 58" fill="none">
      <path
        d="M4 10a6 6 0 0 1 6-6h28l8 8h64a6 6 0 0 1 6 6v30a6 6 0 0 1-6 6H10a6 6 0 0 1-6-6z"
        stroke="var(--app-accent)"
        stroke-width="2"
        stroke-linejoin="round"
      />
    </svg>
  </div>
</template>

<style scoped>
.folder-art {
  position: relative;
  width: 120px;
  height: 96px;
}

.card {
  position: absolute;
  top: 0;
  width: 64px;
  height: 76px;
  box-sizing: border-box;
  background: var(--app-surface);
  border: 1px solid var(--app-border);
  border-radius: 8px;
  box-shadow: 0 2px 6px rgba(15, 23, 42, 0.06);
}

.card.back {
  left: 22px;
  rotate: -8deg;
}

.card.front {
  left: 40px;
  top: 4px;
  rotate: 6deg;
  display: flex;
  flex-direction: column;
  gap: 5px;
  padding: 10px;
}

.pill {
  width: 28px;
  height: 8px;
  margin-bottom: 3px;
  border-radius: 999px;
  background: color-mix(in srgb, var(--p-primary-color) 20%, transparent);
}

.line {
  width: 40px;
  height: 6px;
  border-radius: 3px;
  background: var(--app-border);
}

.line.short {
  width: 32px;
  background: var(--app-surface-sunken);
}

.folder path {
  fill: color-mix(in srgb, var(--p-primary-color) 18%, var(--app-surface));
}

.folder {
  position: absolute;
  left: 0;
  bottom: 0;
}
</style>
