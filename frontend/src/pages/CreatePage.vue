<template>
  <div class="create-page">
    <div class="header">
      <h1>Create Item</h1>
      <p>Write your own item and save it to one or more folders.</p>
    </div>
    <ItemForm />
  </div>
</template>

<script setup lang="ts">
// *********** Load Components ***********
import ItemForm from '@/components/ItemForm.vue'
</script>

<style scoped>
/* The form and its preview fill the page width */
.create-page {
  display: flex;
  flex-direction: column;
}

.header {
  margin-bottom: 1.5rem;
}

.header h1 {
  margin: 0 0 0.25rem;
  font-size: 1.75rem;
  font-weight: 700;
}

.header p {
  margin: 0;
  color: var(--app-text-muted);
}
</style>
