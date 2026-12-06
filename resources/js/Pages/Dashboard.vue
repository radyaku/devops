<script setup>
import { onMounted, ref } from 'vue';
import { Head } from '@inertiajs/vue3';

const health = ref(null);
const loading = ref(true);
const errorMsg = ref('');

const fetchHealth = async () => {
    loading.value = true;
    errorMsg.value = '';
    try {
        const res = await fetch('/health');
        health.value = await res.json();
    } catch (err) {
        errorMsg.value = 'Gagal menghubungi endpoint /health';
    } finally {
        loading.value = false;
    }
};

onMounted(() => {
    fetchHealth();
});
</script>

<template>
    <Head title="DevOps Micro-Lab Dashboard" />

    <div class="min-h-screen bg-slate-950 text-slate-100 flex items-center justify-center p-6">
        <div class="max-w-2xl w-full bg-slate-900 border border-slate-800 rounded-2xl p-8 shadow-2xl">
            <div class="flex flex-wrap items-center justify-between gap-4 border-b border-slate-800 pb-6">
                <div>
                    <span class="inline-flex items-center gap-2 text-xs font-semibold uppercase tracking-wider text-emerald-400 bg-emerald-950/60 border border-emerald-800/60 px-3 py-1 rounded-full">
                        <span class="w-2 h-2 rounded-full bg-emerald-400 animate-pulse"></span>
                        CI/CD GHCR Auto-Deploy
                    </span>
                    <h1 class="text-2xl font-bold mt-3 text-white">Laravel VILT DevOps Lab</h1>
                    <p class="text-sm text-slate-400 mt-1">Nginx Reverse Proxy &bull; PHP-FPM Alpine &bull; Jenkins &bull; GHCR</p>
                </div>

                <div class="text-right bg-slate-950 border border-slate-800 px-4 py-3 rounded-xl">
                    <div class="text-xs text-slate-400">Active Release SHA</div>
                    <div class="font-mono text-lg font-bold text-indigo-400">
                        {{ health?.version || 'loading...' }}
                    </div>
                </div>
            </div>

            <div v-if="errorMsg" class="mt-6 p-4 rounded-xl bg-rose-950/50 border border-rose-800 text-rose-300 text-sm">
                {{ errorMsg }}
            </div>

            <div class="grid grid-cols-1 sm:grid-cols-3 gap-4 mt-6">
                <div class="bg-slate-950/70 border border-slate-800 p-4 rounded-xl">
                    <div class="text-xs text-slate-400">System Status</div>
                    <div class="mt-2 text-lg font-semibold uppercase"
                         :class="health?.status === 'ok' ? 'text-emerald-400' : 'text-rose-400'">
                        {{ loading ? '...' : (health?.status || 'unknown') }}
                    </div>
                </div>

                <div class="bg-slate-950/70 border border-slate-800 p-4 rounded-xl">
                    <div class="text-xs text-slate-400">SQL Database</div>
                    <div class="mt-2 text-lg font-semibold uppercase"
                         :class="health?.services?.database === 'up' ? 'text-emerald-400' : 'text-rose-400'">
                        {{ loading ? '...' : (health?.services?.database || 'unknown') }}
                    </div>
                </div>

                <div class="bg-slate-950/70 border border-slate-800 p-4 rounded-xl">
                    <div class="text-xs text-slate-400">Redis Cache / Queue</div>
                    <div class="mt-2 text-lg font-semibold uppercase"
                         :class="health?.services?.redis === 'up' ? 'text-emerald-400' : 'text-rose-400'">
                        {{ loading ? '...' : (health?.services?.redis || 'unknown') }}
                    </div>
                </div>
            </div>

            <div class="mt-8 pt-6 border-t border-slate-800 flex flex-wrap items-center justify-between gap-4">
                <div class="text-xs text-slate-500">
                    Last checked: <span class="text-slate-300">{{ health?.timestamp || '-' }}</span>
                </div>

                <button
                    @click="fetchHealth"
                    :disabled="loading"
                    class="px-4 py-2 rounded-lg bg-indigo-600 hover:bg-indigo-500 disabled:opacity-50 text-sm font-medium text-white transition cursor-pointer"
                >
                    {{ loading ? 'Memeriksa...' : 'Refresh Health' }}
                </button>
            </div>
        </div>
    </div>
</template>