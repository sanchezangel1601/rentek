<script lang="ts">
	import { onMount } from 'svelte';

	type Rate = { period: 'day' | 'week' | 'month'; amount: number | string; currency?: string };
	type Machine = {
		id: string;
		code: string;
		brand: string;
		model: string;
		name: string;
		category: string;
		description: string;
		specifications: Record<string, string | number>;
		rates: Rate[];
	};
	type Quote = {
		id: string;
		rent_amount: number | string;
		freight_amount: number | string;
		operator_amount: number | string;
		total_amount: number | string;
		route_source: string;
		expires_at: string;
	};
	type Rental = { id: string; status: string };
	type AdvisorResponse = { answer: string; sources: Array<{ title: string; source: string }> };

	const apiUrl = import.meta.env.VITE_API_URL || 'http://localhost:3000/api';
	const categories = ['Todas', 'Excavadora', 'Retroexcavadora', 'Grúa', 'Cargador'];

	function dateOffset(days: number): string {
		const date = new Date();
		date.setDate(date.getDate() + days);
		const year = date.getFullYear();
		const month = String(date.getMonth() + 1).padStart(2, '0');
		const day = String(date.getDate()).padStart(2, '0');
		return `${year}-${month}-${day}`;
	}

	let machines = $state<Machine[]>([]);
	let loading = $state(false);
	let loadError = $state('');
	let searchText = $state('');
	let category = $state('Todas');
	let selectedMachine = $state<Machine | null>(null);
	let startDate = $state(dateOffset(1));
	let endDate = $state(dateOffset(3));
	let destinationAddress = $state('Mérida, Yucatán');
	let destinationLat = $state(21.036);
	let destinationLng = $state(-89.643);
	let withOperator = $state(false);
	let quote = $state<Quote | null>(null);
	let rental = $state<Rental | null>(null);
	let quoteBusy = $state(false);
	let quoteError = $state('');
	let advisorQuestion = $state('');
	let advisorAnswer = $state<AdvisorResponse | null>(null);
	let advisorBusy = $state(false);
	let advisorError = $state('');

	async function api<T>(path: string, init?: RequestInit): Promise<T> {
		const response = await fetch(`${apiUrl}${path}`, {
			...init,
			headers: { 'Content-Type': 'application/json', ...init?.headers }
		});
		const payload: unknown = await response.json().catch(() => null);
		if (!response.ok) {
			const errorBody = payload as { message?: string | string[] } | null;
			const message = Array.isArray(errorBody?.message)
				? errorBody.message.join(', ')
				: errorBody?.message;
			throw new Error(message || `Error del servidor (${response.status})`);
		}
		return payload as T;
	}

	async function loadMachines(): Promise<void> {
		loading = true;
		loadError = '';
		const params = new URLSearchParams();
		if (searchText.trim()) params.set('q', searchText.trim());
		if (category !== 'Todas') params.set('category', category);
		try {
			machines = await api<Machine[]>(`/machines?${params.toString()}`);
		} catch (error) {
			loadError = error instanceof Error ? error.message : 'No se pudo cargar el catálogo.';
		} finally {
			loading = false;
		}
	}

	function chooseMachine(machine: Machine): void {
		selectedMachine = machine;
		quote = null;
		rental = null;
		quoteError = '';
	}

	async function requestQuote(event: SubmitEvent): Promise<void> {
		event.preventDefault();
		if (!selectedMachine) return;
		quoteBusy = true;
		quoteError = '';
		quote = null;
		rental = null;
		try {
			quote = await api<Quote>('/quotes', {
				method: 'POST',
				body: JSON.stringify({
					machineId: selectedMachine.id,
					startDate,
					endDate,
					destinationAddress,
					destinationLat: Number(destinationLat),
					destinationLng: Number(destinationLng),
					withOperator
				})
			});
		} catch (error) {
			quoteError = error instanceof Error ? error.message : 'No se pudo generar la cotización.';
		} finally {
			quoteBusy = false;
		}
	}

	async function confirmRental(): Promise<void> {
		if (!quote) return;
		quoteBusy = true;
		quoteError = '';
		try {
			rental = await api<Rental>('/rentals', {
				method: 'POST',
				body: JSON.stringify({ quoteId: quote.id })
			});
		} catch (error) {
			quoteError = error instanceof Error ? error.message : 'No se pudo confirmar la reserva.';
		} finally {
			quoteBusy = false;
		}
	}

	async function askAdvisor(event: SubmitEvent): Promise<void> {
		event.preventDefault();
		advisorBusy = true;
		advisorError = '';
		advisorAnswer = null;
		try {
			advisorAnswer = await api<AdvisorResponse>('/advisor', {
				method: 'POST',
				body: JSON.stringify({ question: advisorQuestion })
			});
		} catch (error) {
			advisorError = error instanceof Error ? error.message : 'No se pudo consultar al asesor.';
		} finally {
			advisorBusy = false;
		}
	}

	function dailyRate(machine: Machine): string {
		const rate = machine.rates?.find((item) => item.period === 'day');
		if (!rate) return 'Solicitar precio';
		return new Intl.NumberFormat('es-MX', {
			style: 'currency',
			currency: rate.currency || 'MXN',
			maximumFractionDigits: 0
		}).format(Number(rate.amount));
	}

	function money(value: number | string): string {
		return new Intl.NumberFormat('es-MX', {
			style: 'currency',
			currency: 'MXN',
			maximumFractionDigits: 2
		}).format(Number(value));
	}

	onMount(() => {
		void loadMachines();
	});
</script>

<svelte:head>
	<title>Rentek | Renta de maquinaria</title>
	<meta
		name="description"
		content="Explora maquinaria pesada, consulta disponibilidad y solicita una cotización de renta."
	/>
</svelte:head>

<header class="topbar">
	<a class="brand" href="#inicio" aria-label="Rentek, inicio">
		<span class="brand-mark">R</span>
		<span>RENTEK</span>
	</a>
	<nav aria-label="Navegación principal">
		<a href="#catalogo">Maquinaria</a>
		<a href="#asesor">Asesor técnico</a>
	</nav>
	<a class="topbar-cta" href="#catalogo">Cotizar equipo <span aria-hidden="true">↗</span></a>
</header>

<main id="inicio">
	<section class="hero">
		<div class="hero-copy">
			<p class="eyebrow"><span class="live-dot"></span> RENTA DE MAQUINARIA · MÉRIDA, YUCATÁN</p>
			<h1>La máquina correcta.<br /><span>La obra en marcha.</span></h1>
			<p class="hero-description">
				Explora equipos, revisa tarifas y solicita una cotización clara para tu próximo proyecto.
			</p>
			<a class="button button-primary" href="#catalogo">Explorar catálogo <span aria-hidden="true">↓</span></a>
			<div class="hero-proof"><span>01</span> Inventario y tarifas gestionados desde Rentek</div>
		</div>
		<div class="hero-art" aria-label="Ilustración de maquinaria en una obra" role="img">
			<div class="sun"></div>
			<div class="ridge ridge-back"></div>
			<div class="ridge ridge-front"></div>
			<div class="machine-illustration">
				<div class="boom"></div><div class="arm"></div><div class="bucket"></div>
				<div class="cab"><span></span></div><div class="body"></div>
				<div class="track"><i></i><i></i><i></i><i></i></div>
			</div>
			<div class="art-caption"><span class="caption-line"></span><span>FUERZA PARA CONSTRUIR</span></div>
			<div class="art-index">R / 01</div>
		</div>
	</section>

	<section id="catalogo" class="section catalog-section">
		<div class="section-heading">
			<div>
				<p class="eyebrow">01 — CATÁLOGO</p>
				<h2>Equipos listos para <span>tu proyecto</span></h2>
			</div>
			<p class="section-note">Selecciona un equipo para consultar disponibilidad y preparar una cotización.</p>
		</div>

		<form class="filters" onsubmit={(event) => { event.preventDefault(); void loadMachines(); }}>
			<label class="search-field">
				<span class="sr-only">Buscar maquinaria</span>
				<span aria-hidden="true">⌕</span>
				<input bind:value={searchText} placeholder="Buscar equipo, marca o categoría" />
			</label>
			<label class="select-field">
				<span class="sr-only">Filtrar por categoría</span>
				<select bind:value={category}>
					{#each categories as item}
						<option value={item}>{item === 'Todas' ? 'Todas las categorías' : item}</option>
					{/each}
				</select>
			</label>
			<button class="button button-dark" type="submit" disabled={loading}>
				{loading ? 'Buscando…' : 'Buscar'}
			</button>
		</form>

		{#if loadError}
			<div class="notice notice-error" role="alert">
				<div><strong>No se pudo cargar el catálogo.</strong><p>{loadError}</p></div>
				<button class="button button-dark" onclick={() => void loadMachines()}>Reintentar</button>
			</div>
		{:else if loading && machines.length === 0}
			<div class="catalog-state" role="status">Conectando con el inventario…</div>
		{:else if machines.length === 0}
			<div class="catalog-state">No hay equipos disponibles con esos filtros.</div>
		{:else}
			<div class="machine-grid">
				{#each machines as machine (machine.id)}
					<article class:machine-selected={selectedMachine?.id === machine.id} class="machine-card">
						<div class="machine-art" aria-hidden="true">
							<span class="machine-number">{machine.code}</span>
							<span class="machine-icon">
								{machine.category === 'Grúa' ? '↗' : machine.category === 'Cargador' ? '▰' : '⌁'}
							</span>
							<span class="category-label">{machine.category}</span>
						</div>
						<div class="machine-content">
							<p class="machine-brand">{machine.brand} · {machine.model}</p>
							<h3>{machine.name}</h3>
							<p class="machine-description">{machine.description}</p>
							<div class="machine-footer">
								<p class="rate">{dailyRate(machine)} <small>/ día</small></p>
								<button class="select-machine" onclick={() => chooseMachine(machine)}>
									Cotizar <span aria-hidden="true">↗</span>
								</button>
							</div>
						</div>
					</article>
				{/each}
			</div>
		{/if}

		{#if selectedMachine}
			<section class="quote-panel" aria-labelledby="quote-title">
				<div class="quote-heading">
					<div>
						<p class="eyebrow">COTIZACIÓN · {selectedMachine.code}</p>
						<h3 id="quote-title">{selectedMachine.name}</h3>
					</div>
					<button class="close-button" aria-label="Cerrar cotización" onclick={() => { selectedMachine = null; quote = null; rental = null; }}>×</button>
				</div>
				{#if rental}
					<div class="notice notice-success" role="status">
						<div><strong>Reserva creada</strong><p>Folio {rental.id} · Estado: {rental.status}</p></div>
					</div>
				{:else}
					<form class="quote-form" onsubmit={requestQuote}>
						<label>Fecha de inicio <input type="date" bind:value={startDate} required /></label>
						<label>Fecha de devolución <input type="date" bind:value={endDate} required /></label>
						<label class="address-field">Dirección de la obra <input bind:value={destinationAddress} maxlength="300" required /></label>
						<div class="coordinate-fields">
							<label>Latitud <input type="number" step="any" min="-90" max="90" bind:value={destinationLat} required /></label>
							<label>Longitud <input type="number" step="any" min="-180" max="180" bind:value={destinationLng} required /></label>
						</div>
						<label class="operator-option"><input type="checkbox" bind:checked={withOperator} /> Incluir operador</label>
						<button class="button button-primary" type="submit" disabled={quoteBusy}>
							{quoteBusy ? 'Calculando…' : 'Calcular cotización'}
						</button>
					</form>
					{#if quoteError}<p class="form-error" role="alert">{quoteError}</p>{/if}
					{#if quote}
						<div class="quote-summary">
							<div><span>Renta</span><strong>{money(quote.rent_amount)}</strong></div>
							<div><span>Flete</span><strong>{money(quote.freight_amount)}</strong></div>
							<div><span>Operador</span><strong>{money(quote.operator_amount)}</strong></div>
							<div class="quote-total"><span>Total estimado</span><strong>{money(quote.total_amount)}</strong></div>
							<p class="estimate-note">
								{quote.route_source === 'google_maps'
									? 'Ruta calculada con Google Maps.'
									: 'Flete aproximado en línea recta; configura Google Maps para obtener la ruta real.'}
								Cotización válida hasta {new Date(quote.expires_at).toLocaleString('es-MX')}.
							</p>
							<button class="button button-dark" onclick={() => void confirmRental()} disabled={quoteBusy}>
								{quoteBusy ? 'Confirmando…' : 'Confirmar reserva'}
							</button>
						</div>
					{/if}
				{/if}
			</section>
		{/if}
	</section>

	<section id="asesor" class="advisor-section">
		<div class="advisor-copy">
			<p class="eyebrow">02 — ASESORÍA TÉCNICA</p>
			<h2>¿Qué necesita<br />tu <span>obra?</span></h2>
			<p>Cuéntanos sobre terreno, profundidad, carga y duración. El asistente consulta información técnica y el inventario vigente.</p>
			<div class="advisor-disclaimer">La recomendación es una guía inicial. Valida las especificaciones y condiciones de operación antes de rentar.</div>
		</div>
		<div class="advisor-card">
			<div class="advisor-card-head"><span class="assistant-mark">R</span><div><strong>Asesor Rentek</strong><small>Recomendación técnica</small></div><span class="advisor-status">●</span></div>
			<form onsubmit={askAdvisor}>
				<label for="question">Describe tu proyecto</label>
				<textarea id="question" bind:value={advisorQuestion} minlength="10" maxlength="4000" required placeholder="Ej. Necesito excavar una zanja de 3 m en terreno arcilloso durante dos semanas…"></textarea>
				<button class="button button-primary" type="submit" disabled={advisorBusy}>
					{advisorBusy ? 'Analizando…' : 'Consultar asesor'} <span aria-hidden="true">↗</span>
				</button>
			</form>
			{#if advisorError}<p class="form-error" role="alert">{advisorError}</p>{/if}
			{#if advisorAnswer}
				<div class="advisor-answer">
					<strong>Recomendación</strong>
					<p>{advisorAnswer.answer}</p>
					{#if advisorAnswer.sources.length}
						<div class="source-list">
							<span>Fuentes técnicas</span>
							{#each advisorAnswer.sources as source}
								<small>{source.title} · {source.source}</small>
							{/each}
						</div>
					{/if}
				</div>
			{/if}
		</div>
	</section>
</main>

<footer>
	<a class="brand" href="#inicio"><span class="brand-mark">R</span><span>RENTEK</span></a>
	<p>Maquinaria para construir lo que sigue.</p>
	<span>© Rentek · Mérida, Yucatán</span>
</footer>

<style>
	:global(*) { box-sizing: border-box; }
	:global(html) { scroll-behavior: smooth; }
	:global(body) { margin: 0; background: #f7f7f4; color: #20231f; font-family: Inter, "Segoe UI", Arial, sans-serif; }
	:global(button), :global(input), :global(select), :global(textarea) { font: inherit; }
	:global(a) { color: inherit; text-decoration: none; }
	.topbar { height: 76px; padding: 0 max(6.5vw, 24px); display: flex; align-items: center; justify-content: space-between; background: #fbfbf8; border-bottom: 1px solid #e8e9e3; }
	.brand { display: inline-flex; gap: 10px; align-items: center; font-size: 15px; font-weight: 850; letter-spacing: .14em; }
	.brand-mark, .assistant-mark { display: grid; place-items: center; width: 31px; height: 31px; border-radius: 8px; background: #d7ed43; color: #1d2710; font-size: 17px; font-weight: 900; letter-spacing: 0; }
	.topbar nav { display: flex; gap: 38px; color: #676b63; font-size: 13px; font-weight: 600; }
	.topbar nav a:hover, footer a:hover { color: #73851e; }
	.topbar-cta { padding: 12px 17px; border: 1px solid #dfe1d9; border-radius: 5px; font-size: 12px; font-weight: 750; }
	.topbar-cta span { padding-left: 14px; color: #7d9227; }
	main { overflow: hidden; }
	.hero { display: grid; grid-template-columns: 1fr 1.04fr; min-height: 515px; padding: 0 max(6.5vw, 24px); background: #f1f3eb; }
	.hero-copy { align-self: center; padding: 66px 20px 70px 0; }
	.eyebrow { margin: 0 0 20px; color: #72796b; font-size: 10px; font-weight: 800; letter-spacing: .17em; }
	.live-dot { display: inline-block; width: 7px; height: 7px; margin-right: 7px; border-radius: 50%; background: #9ab52c; }
	h1, h2, h3, p { margin-top: 0; }
	h1 { margin-bottom: 18px; font-size: clamp(42px, 5vw, 67px); line-height: .99; letter-spacing: -.055em; font-weight: 780; }
	h1 span, h2 span { color: #80952a; }
	.hero-description { max-width: 430px; margin-bottom: 26px; color: #646a5e; font-size: 15px; line-height: 1.75; }
	.button { display: inline-flex; justify-content: center; align-items: center; gap: 18px; min-height: 44px; padding: 0 19px; border: 0; border-radius: 4px; cursor: pointer; font-size: 12px; font-weight: 750; transition: background .15s, transform .15s; }
	.button:hover:not(:disabled) { transform: translateY(-1px); }
	.button:disabled { cursor: wait; opacity: .63; }
	.button-primary { background: #d7ed43; color: #222b10; }
	.button-primary:hover:not(:disabled) { background: #c9e02f; }
	.button-dark { background: #282d25; color: white; }
	.button-dark:hover:not(:disabled) { background: #434a3c; }
	.hero-proof { margin-top: 34px; color: #777b70; font-size: 11px; }
	.hero-proof span { margin-right: 10px; color: #899a44; font-weight: 800; }
	.hero-art { position: relative; min-height: 430px; align-self: stretch; overflow: hidden; background: #e6eadb; }
	.sun { position: absolute; top: 60px; right: 15%; width: 110px; height: 110px; border-radius: 50%; background: #d5e496; }
	.ridge { position: absolute; right: -8%; bottom: 0; left: -8%; height: 47%; background: #b7c58c; clip-path: polygon(0 53%, 17% 39%, 30% 58%, 48% 31%, 63% 49%, 83% 19%, 100% 43%, 100% 100%, 0 100%); }
	.ridge-front { height: 30%; background: #929e69; clip-path: polygon(0 45%, 20% 20%, 35% 50%, 52% 30%, 71% 53%, 86% 22%, 100% 48%, 100% 100%, 0 100%); }
	.machine-illustration { position: absolute; z-index: 1; bottom: 18%; left: 28%; width: 48%; height: 38%; }
	.boom, .arm { position: absolute; z-index: 2; height: 13px; border: 7px solid #263024; background: #c3db3d; transform-origin: left center; }
	.boom { top: 27%; left: 50%; width: 68%; transform: rotate(-42deg); }
	.arm { top: -12%; left: 91%; width: 59%; transform: rotate(69deg); }
	.bucket { position: absolute; z-index: 3; top: 41%; right: -27%; width: 34px; height: 29px; border: 7px solid #263024; border-top: 0; border-radius: 0 0 50% 40%; transform: rotate(30deg); }
	.cab { position: absolute; z-index: 4; left: 37%; bottom: 29%; width: 27%; height: 45%; border: 7px solid #252c23; background: #cedf87; clip-path: polygon(20% 0, 82% 0, 100% 100%, 0 100%); }
	.cab span { position: absolute; inset: 9% 23% 29% 30%; background: #687258; }
	.body { position: absolute; z-index: 3; left: 9%; bottom: 24%; width: 69%; height: 28%; border: 7px solid #252c23; background: #c3db3d; }
	.track { position: absolute; bottom: 5%; left: 7%; display: flex; justify-content: space-evenly; align-items: center; width: 78%; height: 27%; border: 7px solid #252c23; border-radius: 22px; background: #343a30; }
	.track i { width: 8px; height: 8px; border-radius: 50%; background: #98a084; }
	.art-caption { position: absolute; bottom: 29px; left: 30px; display: flex; gap: 11px; align-items: center; color: #f4f6e8; font-size: 9px; font-weight: 750; letter-spacing: .16em; }
	.caption-line { width: 26px; height: 2px; background: #d7ed43; }
	.art-index { position: absolute; right: 28px; bottom: 27px; color: #f4f6e8; font-size: 10px; font-weight: 700; }
	.section { padding: 91px max(6.5vw, 24px) 100px; }
	.section-heading { display: flex; align-items: end; justify-content: space-between; gap: 30px; margin-bottom: 33px; }
	.section-heading .eyebrow, .advisor-copy .eyebrow { margin-bottom: 15px; }
	h2 { margin-bottom: 0; font-size: clamp(30px, 3.2vw, 43px); letter-spacing: -.045em; line-height: 1.1; }
	.section-note { max-width: 340px; margin-bottom: 4px; color: #73776e; font-size: 12px; line-height: 1.7; }
	.filters { display: flex; gap: 10px; margin-bottom: 24px; }
	.search-field, .select-field { display: flex; align-items: center; gap: 10px; min-height: 44px; padding: 0 13px; border: 1px solid #e2e4dc; border-radius: 4px; background: white; color: #8a8e83; }
	.search-field { flex: 1; }
	.search-field > span { font-size: 20px; }
	.search-field input, .select-field select { width: 100%; border: 0; outline: 0; background: transparent; color: #33382e; font-size: 12px; }
	.select-field { min-width: 205px; }
	.select-field select { cursor: pointer; }
	.catalog-state { padding: 55px 20px; border: 1px dashed #dfe2d7; color: #73776e; text-align: center; font-size: 13px; }
	.notice { display: flex; justify-content: space-between; align-items: center; gap: 20px; margin: 15px 0; padding: 18px 20px; border-radius: 5px; }
	.notice p { margin: 5px 0 0; font-size: 12px; }
	.notice-error { border: 1px solid #efcaca; background: #fff5f4; color: #863d36; }
	.notice-success { border: 1px solid #d9e7a5; background: #f6f9e9; color: #414d20; }
	.machine-grid { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 16px; }
	.machine-card { overflow: hidden; border: 1px solid #e8e9e3; border-radius: 5px; background: #fff; transition: border-color .2s, transform .2s; }
	.machine-card:hover, .machine-selected { border-color: #9bb037; transform: translateY(-2px); }
	.machine-art { position: relative; display: grid; place-items: center; height: 165px; overflow: hidden; background: #eef0e8; }
	.machine-art::before, .machine-art::after { position: absolute; right: -14%; bottom: -37%; width: 80%; height: 80%; border-radius: 50%; background: #dce3c6; content: ""; }
	.machine-art::after { right: auto; bottom: -55%; left: -19%; width: 90%; height: 80%; background: #cdd7ac; }
	.machine-number, .category-label, .machine-icon { position: absolute; z-index: 1; }
	.machine-number { top: 14px; left: 15px; color: #7b806f; font-size: 9px; font-weight: 750; letter-spacing: .12em; }
	.category-label { right: 13px; bottom: 13px; padding: 6px 9px; border-radius: 20px; background: #fff; color: #646a58; font-size: 9px; font-weight: 700; }
	.machine-icon { color: #8ea62c; font-size: 84px; line-height: 1; font-weight: 800; text-shadow: 2px 3px 0 #343b2f; transform: rotate(-8deg); }
	.machine-content { padding: 17px 17px 15px; }
	.machine-brand { margin-bottom: 7px; color: #818579; font-size: 9px; font-weight: 750; letter-spacing: .1em; text-transform: uppercase; }
	.machine-content h3 { min-height: 39px; margin-bottom: 8px; font-size: 15px; letter-spacing: -.02em; }
	.machine-description { min-height: 48px; margin-bottom: 16px; color: #777b73; font-size: 11px; line-height: 1.55; }
	.machine-footer { display: flex; align-items: center; justify-content: space-between; padding-top: 12px; border-top: 1px solid #eff0ec; }
	.rate { margin: 0; font-size: 15px; font-weight: 800; }
	.rate small { color: #8a8d84; font-size: 10px; font-weight: 500; }
	.select-machine { padding: 8px 0 8px 8px; border: 0; background: transparent; color: #667b1c; cursor: pointer; font-size: 11px; font-weight: 750; }
	.select-machine span { margin-left: 5px; }
	.quote-panel { max-width: 800px; margin: 32px auto 0; padding: 25px; border: 1px solid #e1e4d7; border-radius: 6px; background: white; box-shadow: 0 12px 35px #313c1710; }
	.quote-heading { display: flex; justify-content: space-between; align-items: start; padding-bottom: 20px; border-bottom: 1px solid #eceee8; }
	.quote-heading .eyebrow { margin-bottom: 7px; }
	.quote-heading h3 { margin-bottom: 0; font-size: 21px; }
	.close-button { border: 0; background: none; color: #73776e; cursor: pointer; font-size: 26px; }
	.quote-form { display: grid; grid-template-columns: 1fr 1fr; gap: 15px; padding-top: 20px; }
	.quote-form label, .advisor-card form label { display: grid; gap: 7px; color: #575d52; font-size: 11px; font-weight: 700; }
	.quote-form input, .advisor-card textarea { min-height: 40px; padding: 10px; border: 1px solid #e1e3dc; border-radius: 4px; background: #fff; color: #31372d; outline-color: #adbf58; font-size: 12px; }
	.address-field { grid-column: 1 / -1; }
	.coordinate-fields { display: flex; gap: 10px; }
	.coordinate-fields label { min-width: 0; flex: 1; }
	.operator-option { display: flex !important; grid-auto-flow: column; justify-content: start; align-items: center; }
	.operator-option input { min-height: 0; accent-color: #8aa12a; }
	.quote-form > .button { grid-column: 1 / -1; justify-self: start; }
	.quote-summary { display: grid; gap: 10px; margin-top: 20px; padding: 18px; background: #f7f8f2; }
	.quote-summary > div { display: flex; justify-content: space-between; color: #656a60; font-size: 12px; }
	.quote-summary strong { color: #282d25; }
	.quote-total { padding-top: 12px; border-top: 1px solid #dfe3d2; font-size: 15px !important; font-weight: 800; }
	.estimate-note { color: #777c70; font-size: 10px; line-height: 1.6; }
	.quote-summary .button { justify-self: start; }
	.form-error { margin: 12px 0 0; color: #a13e35; font-size: 12px; line-height: 1.55; }
	.advisor-section { display: grid; grid-template-columns: .8fr 1fr; gap: 9vw; align-items: center; padding: 85px max(10vw, 24px); background: #262d24; color: #f5f6ef; }
	.advisor-copy .eyebrow { color: #b2bf8e; }
	.advisor-copy h2 { margin-bottom: 18px; font-size: clamp(36px, 4vw, 52px); }
	.advisor-copy h2 span { color: #d7ed43; }
	.advisor-copy > p:not(.eyebrow) { max-width: 390px; color: #bbc0b2; font-size: 13px; line-height: 1.8; }
	.advisor-disclaimer { max-width: 370px; margin-top: 25px; padding-left: 13px; border-left: 2px solid #a8c139; color: #aeb5a5; font-size: 10px; line-height: 1.7; }
	.advisor-card { padding: 24px; border: 1px solid #454c40; border-radius: 6px; background: #30372d; }
	.advisor-card-head { display: flex; align-items: center; gap: 11px; margin-bottom: 22px; }
	.advisor-card-head > div { display: grid; gap: 4px; }
	.advisor-card-head strong { font-size: 12px; }
	.advisor-card-head small { color: #b1b8a8; font-size: 10px; }
	.advisor-status { margin-left: auto; color: #c8df56; font-size: 11px; }
	.advisor-card form { display: grid; gap: 11px; }
	.advisor-card form label { color: #d0d4c9; }
	.advisor-card textarea { min-height: 111px; resize: vertical; border-color: #50574c; background: #272d25; color: #f5f6ef; line-height: 1.6; }
	.advisor-card textarea::placeholder { color: #8b9484; }
	.advisor-card form .button { justify-self: start; }
	.advisor-card .form-error { color: #ffb4a9; }
	.advisor-answer { margin-top: 21px; padding: 17px; border: 1px solid #4b5541; background: #293027; }
	.advisor-answer > strong { color: #d7ed43; font-size: 11px; }
	.advisor-answer p { margin: 9px 0 0; color: #e3e5dc; font-size: 12px; line-height: 1.75; white-space: pre-line; }
	.source-list { display: grid; gap: 5px; margin-top: 15px; padding-top: 12px; border-top: 1px solid #454c40; color: #bdc3b4; font-size: 10px; }
	.source-list span { margin-bottom: 3px; font-weight: 700; }
	footer { display: flex; justify-content: space-between; align-items: center; gap: 20px; padding: 24px max(6.5vw, 24px); background: #20251f; color: #d8dbd2; }
	footer .brand { font-size: 12px; }
	footer .brand-mark { width: 26px; height: 26px; font-size: 14px; }
	footer p, footer > span { margin: 0; color: #9da497; font-size: 10px; }
	.sr-only { position: absolute; width: 1px; height: 1px; padding: 0; overflow: hidden; clip: rect(0, 0, 0, 0); white-space: nowrap; border: 0; }
	@media (max-width: 1000px) {
		.machine-grid { grid-template-columns: repeat(2, minmax(0, 1fr)); }
		.advisor-section { gap: 5vw; }
	}
	@media (max-width: 700px) {
		.topbar { height: 64px; }
		.topbar nav { gap: 14px; font-size: 11px; }
		.topbar-cta { display: none; }
		.hero { grid-template-columns: 1fr; padding-top: 25px; }
		.hero-copy { padding: 37px 0 35px; }
		.hero-art { min-height: 310px; margin: 0 -24px; }
		.section { padding-top: 66px; padding-bottom: 70px; }
		.section-heading { display: block; }
		.section-note { margin-top: 15px; }
		.filters { flex-wrap: wrap; }
		.search-field { flex-basis: 100%; }
		.select-field { flex: 1; }
		.machine-grid { grid-template-columns: 1fr; }
		.machine-art { height: 190px; }
		.quote-form { grid-template-columns: 1fr; }
		.address-field, .quote-form > .button { grid-column: auto; }
		.advisor-section { grid-template-columns: 1fr; padding-top: 66px; padding-bottom: 66px; }
		footer { flex-wrap: wrap; }
		footer > p { order: 2; flex-basis: 100%; }
	}
</style>
