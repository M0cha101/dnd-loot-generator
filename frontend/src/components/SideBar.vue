<template>
  <div class="sidebar">
    <h1>Loot Generator</h1>
    <Divider />
    <div class="folder-div">
      <h3>Folders</h3>
      <Button class="button" size="small" icon="pi pi-plus" aria-label="New folder" />
    </div>
    <Listbox :options="folders" class="folder-list" />
  </div>
</template>

<script setup lang="ts">
// *********** Load Libraries ************

// *********** Load Components ***********
import Listbox from 'primevue/listbox'
import Divider from 'primevue/divider'
import Button from 'primevue/button'

// *********** Initialize Stores *********

// *********** Props *********************

// *********** Variables *****************

// *********** Computed Variables ********

// *********** Methods *******************

// *********** Lifecycle Hooks ***********
</script>

<style scoped>

.folder-div {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 1rem;
}

.button {
  border: 1px solid #ccc;
  background-color: #f9f9f9;
  color: #333;
}

.folder-list {
  width: 100%;
}

.sidebar :deep(.p-listbox) {
  border: none;
  box-shadow: none;
  background: transparent;
}

</style>
