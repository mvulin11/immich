<script lang="ts">
  interface Props {
    variant?: 'inline' | 'icon' | 'stacked';
    size?: 'tiny' | 'small' | 'medium' | 'large' | 'giant';
    class?: string;
  }

  let { variant = 'inline', size = 'medium', class: className = '' }: Props = $props();

  const uid = $props.id();
  const gradientId = `mazzocchi-monogram-grad-${uid}`;

  const iconSizeMap: Record<NonNullable<Props['size']>, string> = {
    tiny: 'size-7',
    small: 'size-9',
    medium: 'size-10',
    large: 'size-14',
    giant: 'size-20',
  };

  const iconSizeClass = $derived(iconSizeMap[size]);
</script>

{#snippet monogram(sizeClass: string)}
  <svg
    xmlns="http://www.w3.org/2000/svg"
    viewBox="0 0 64 64"
    fill="none"
    aria-hidden="true"
    class="shrink-0 drop-shadow-xs {sizeClass}"
  >
    <defs>
      <linearGradient id={gradientId} x1="6" y1="4" x2="58" y2="60" gradientUnits="userSpaceOnUse">
        <stop offset="0%" stop-color="#c47c28" />
        <stop offset="55%" stop-color="#9a5b13" />
        <stop offset="100%" stop-color="#76430a" />
      </linearGradient>
    </defs>
    <rect x="2" y="2" width="60" height="60" rx="15" fill="url(#{gradientId})" />
    <rect x="6.5" y="6.5" width="51" height="51" rx="11" stroke="#f9efe1" stroke-opacity="0.3" stroke-width="1.25" />
    <path
      d="M15.5 20.5H22.2L32 35.8L41.8 20.5H48.5V22.4H46.2V42.6H48.5V44.5H39.8V42.6H42.1V26.4L32.7 41.2H31.3L21.9 26.4V42.6H24.2V44.5H15.5V42.6H17.8V22.4H15.5V20.5Z"
      fill="#faf8f5"
    />
    <path d="M32 16.4L33.1 19.3L36 20.4L33.1 21.5L32 24.4L30.9 21.5L28 20.4L30.9 19.3L32 16.4Z" fill="#f5cb86" />
  </svg>
{/snippet}

{#if variant === 'icon'}
  <span
    class="inline-flex items-center justify-center select-none {className}"
    role="img"
    aria-label="Mazzocchi Photos"
  >
    {@render monogram(iconSizeClass)}
  </span>
{:else if variant === 'stacked'}
  <span
    class="inline-flex flex-col items-center gap-2.5 text-center select-none {className}"
    aria-label="Mazzocchi Photos"
  >
    {@render monogram(iconSizeClass)}
    <span class="flex flex-col items-center">
      <span class="font-serif text-2xl/tight font-semibold tracking-tight text-dark">Mazzocchi</span>
      <span class="mt-0.5 text-[0.7rem] leading-none font-semibold tracking-[0.22em] text-primary uppercase"
        >Photos</span
      >
    </span>
  </span>
{:else}
  <span class="inline-flex items-center gap-2.5 select-none {className}" aria-label="Mazzocchi Photos">
    {@render monogram('size-9')}
    <span class="flex flex-col">
      <span class="font-serif text-[1.125rem] leading-[1.08] font-semibold tracking-[-0.015em] text-dark"
        >Mazzocchi</span
      >
      <span class="mt-0.5 text-[0.625rem] leading-none font-semibold tracking-[0.2em] text-primary uppercase"
        >Photos</span
      >
    </span>
  </span>
{/if}
