<template>
  <div>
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
.header {
  margin-bottom: 1rem;
}
</style>
