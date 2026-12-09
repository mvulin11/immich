<script lang="ts">
  import BrandLogo from '#lib/components/shared-components/BrandLogo.svelte';
  import { Card, CardBody, CardHeader, Heading, VStack } from '@immich/ui';
  import type { Snippet } from 'svelte';

  interface Props {
    title?: string;
    subtitle?: string;
    children?: Snippet;
    withHeader?: boolean;
    withBackdrop?: boolean;
  }

  let { title, subtitle, children, withHeader = true, withBackdrop = true }: Props = $props();
</script>

<section class="relative isolate flex min-h-dvh min-w-dvw items-center justify-center bg-light p-4">
  {#if withBackdrop}
    <div class="pointer-events-none absolute inset-0 -z-10 overflow-hidden" aria-hidden="true">
      <div
        class="absolute top-[-15%] left-1/2 h-136 w-184 -translate-x-1/2 rounded-full bg-primary/14 blur-[130px] dark:bg-primary/12"
      ></div>
      <div
        class="absolute right-[-10%] bottom-[-18%] h-112 w-xl rounded-full bg-primary-300/20 blur-[120px] dark:bg-primary-200/18"
      ></div>
    </div>
  {/if}

  <Card
    color="secondary"
    class="m-2 w-full max-w-md border border-light-300 bg-light-50 shadow-xl dark:border-light-200 dark:bg-light-100"
  >
    {#if withHeader}
      <CardHeader class="mt-6 pb-2">
        <VStack gap={2} class="text-center">
          <BrandLogo variant="icon" size="giant" class="mb-1" />
          {#if title}
            <Heading size="large" class="font-serif text-3xl font-semibold tracking-tight text-dark" tag="h1">
              {title}
            </Heading>
          {/if}
          {#if subtitle}
            <p class="text-sm font-medium tracking-wide text-muted">{subtitle}</p>
          {/if}
        </VStack>
      </CardHeader>
    {/if}

    <CardBody class="p-8 pt-6">
      {@render children?.()}
    </CardBody>
  </Card>
</section>
