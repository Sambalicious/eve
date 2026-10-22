import * as React from "react"
import { Toast as ToastPrimitive } from "@base-ui/react/toast"
import { cn } from "cn"

import {
  createToastPlacement,
  type ToastPlacement,
  type ToastPosition,
} from "@/shared/lib/toast-placement"
import { useIsMobile } from "@/shared/lib/use-mobile"
import { Button } from "@/shared/ui/button"
import {
  XIcon,
  CircleCheckIcon,
  InfoIcon,
  TriangleAlertIcon,
  OctagonXIcon,
  Loader2Icon,
} from "lucide-react"

const toast = ToastPrimitive.createToastManager()

function ToastProvider({ ...props }: ToastPrimitive.Provider.Props) {
  return <ToastPrimitive.Provider {...props} />
}

function ToastPortal({ ...props }: ToastPrimitive.Portal.Props) {
  return <ToastPrimitive.Portal data-slot="toast-portal" {...props} />
}

function ToastViewport({ className, ...props }: ToastPrimitive.Viewport.Props) {
  return (
    <ToastPrimitive.Viewport
      data-slot="toast-viewport"
      className={cn(
        "pointer-events-none fixed z-50 mx-auto w-auto max-w-sm outline-none",
        "left-[max(1rem,env(safe-area-inset-left,0px))] right-[max(1rem,env(safe-area-inset-right,0px))]",
        // Below md, data-position (from the newest toast) picks the half. Top sits under the
        // sticky header and safe area; the portal renders outside the AppShell that sets
        // --header-height, hence the fallback. Bottom sits above the home indicator.
        "max-md:data-[position=top]:top-[calc(var(--header-height,3.5rem)+env(safe-area-inset-top,0px)+0.5rem)] max-md:data-[position=top]:bottom-auto",
        "max-md:data-[position=bottom]:top-auto max-md:data-[position=bottom]:bottom-[max(1rem,calc(env(safe-area-inset-bottom,0px)+0.5rem))]",
        // md and up: bottom-right, as before.
        "md:top-auto md:bottom-4 md:right-4 md:left-auto md:mx-0 md:w-full",
        className
      )}
      {...props}
    />
  )
}

/**
 * `data-position="top"` (set by ToastList below 768px, design-spec.r1) anchors the stack to the
 * top, stacks it downward and enters from above. The stack and enter
 * directions are signs, so one set of transforms serves both positions.
 */
function Toast({ className, ...props }: ToastPrimitive.Root.Props) {
  return (
    <ToastPrimitive.Root
      data-slot="toast"
      className={cn(
        "group/toast pointer-events-auto absolute right-0 bottom-0 z-[calc(1000-var(--toast-index))] w-full origin-bottom rounded-xl border bg-popover text-popover-foreground shadow-overlay will-change-transform outline-none select-none focus-visible:border-ring focus-visible:ring-3 focus-visible:ring-ring/40",
        "data-[position=top]:top-0 data-[position=top]:bottom-auto data-[position=top]:origin-top",
        "[--stack-sign:-1] [--enter-sign:1] [--enter-distance:150%] data-[position=top]:[--stack-sign:1] data-[position=top]:[--enter-sign:-1]",
        "[--gap:0.75rem] [--height:var(--toast-frontmost-height,var(--toast-height))] [--offset-y:calc(var(--stack-sign)*(var(--toast-offset-y)+var(--toast-index)*var(--gap))+var(--toast-swipe-movement-y))] [--peek:0.75rem] [--scale:calc(max(0,1-(var(--toast-index)*0.1)))] [--shrink:calc(1-var(--scale))]",
        "h-(--height) [transform:translateX(var(--toast-swipe-movement-x))_translateY(calc(var(--toast-swipe-movement-y)+var(--stack-sign)*(var(--toast-index)*var(--peek)+var(--shrink)*var(--height))))_scale(var(--scale))] [transition:transform_200ms_cubic-bezier(0.25,1,0.5,1),opacity_200ms_cubic-bezier(0.25,1,0.5,1),height_150ms_cubic-bezier(0.25,1,0.5,1)]",
        // DESIGN.md motion: enter and reflow 200ms, every exit 150ms (design-spec.r2).
        "data-ending-style:[transition-duration:150ms]",
        // Reduced motion: opacity only. --enter-distance 0 removes every slide; swipe still follows the finger.
        "motion-reduce:transition-opacity motion-reduce:duration-150 motion-reduce:ease-[cubic-bezier(0.25,1,0.5,1)] motion-reduce:[--enter-distance:0px] motion-reduce:data-starting-style:opacity-0 motion-reduce:data-ending-style:opacity-0",
        "after:absolute after:top-full after:left-0 after:h-[calc(var(--gap)+1px)] after:w-full after:content-[''] data-[position=top]:after:top-auto data-[position=top]:after:bottom-full",
        "data-expanded:h-(--toast-height) data-expanded:[transform:translateX(var(--toast-swipe-movement-x))_translateY(var(--offset-y))]",
        "data-limited:opacity-0 data-starting-style:[transform:translateY(calc(var(--enter-sign)*var(--enter-distance)))]",
        "[&[data-ending-style]:not([data-limited]):not([data-swipe-direction])]:[transform:translateY(calc(var(--enter-sign)*var(--enter-distance)))]",
        "data-ending-style:data-[swipe-direction=down]:[transform:translateY(calc(var(--toast-swipe-movement-y)+var(--enter-distance)))]",
        "data-ending-style:data-[swipe-direction=left]:[transform:translateX(calc(var(--toast-swipe-movement-x)-var(--enter-distance)))_translateY(var(--offset-y))]",
        "data-ending-style:data-[swipe-direction=right]:[transform:translateX(calc(var(--toast-swipe-movement-x)+var(--enter-distance)))_translateY(var(--offset-y))]",
        "data-ending-style:data-[swipe-direction=up]:[transform:translateY(calc(var(--toast-swipe-movement-y)-var(--enter-distance)))]",
        "data-expanded:data-ending-style:data-[swipe-direction=down]:[transform:translateY(calc(var(--toast-swipe-movement-y)+var(--enter-distance)))]",
        "data-expanded:data-ending-style:data-[swipe-direction=left]:[transform:translateX(calc(var(--toast-swipe-movement-x)-var(--enter-distance)))_translateY(var(--offset-y))]",
        "data-expanded:data-ending-style:data-[swipe-direction=right]:[transform:translateX(calc(var(--toast-swipe-movement-x)+var(--enter-distance)))_translateY(var(--offset-y))]",
        "data-expanded:data-ending-style:data-[swipe-direction=up]:[transform:translateY(calc(var(--toast-swipe-movement-y)-var(--enter-distance)))]",
        className
      )}
      {...props}
    />
  )
}

function ToastContent({ className, ...props }: ToastPrimitive.Content.Props) {
  return (
    <ToastPrimitive.Content
      data-slot="toast-content"
      className={cn(
        "flex h-full items-center gap-3 overflow-hidden p-4 transition-opacity duration-200 ease-[cubic-bezier(0.25,1,0.5,1)] motion-reduce:duration-150 data-behind:opacity-0 data-expanded:opacity-100",
        className
      )}
      {...props}
    />
  )
}

function ToastTitle({ className, ...props }: ToastPrimitive.Title.Props) {
  return (
    <ToastPrimitive.Title
      data-slot="toast-title"
      className={cn("text-sm font-medium", className)}
      {...props}
    />
  )
}

function ToastDescription({
  className,
  ...props
}: ToastPrimitive.Description.Props) {
  return (
    <ToastPrimitive.Description
      data-slot="toast-description"
      className={cn("text-sm text-muted-foreground", className)}
      {...props}
    />
  )
}

function ToastAction({
  className,
  render = <Button variant="outline" size="sm" />,
  ...props
}: ToastPrimitive.Action.Props) {
  return (
    <ToastPrimitive.Action
      data-slot="toast-action"
      render={render}
      className={cn("shrink-0", className)}
      {...props}
    />
  )
}

function ToastClose({
  className,
  children,
  render = <Button variant="ghost" size="icon-sm" />,
  ...props
}: ToastPrimitive.Close.Props) {
  return (
    <ToastPrimitive.Close
      data-slot="toast-close"
      aria-label="Close toast"
      render={render}
      className={cn(
        "relative shrink-0 text-muted-foreground after:absolute after:-inset-2 after:content-[''] hover:text-foreground",
        className
      )}
      {...props}
    >
      {children ?? <XIcon aria-hidden="true" />}
    </ToastPrimitive.Close>
  )
}

function ToastIcon({ type }: { type: string | undefined }) {
  let icon: React.ReactNode = null

  if (type === "success") {
    icon = <CircleCheckIcon aria-hidden="true" />
  }

  if (type === "info") {
    icon = <InfoIcon aria-hidden="true" />
  }

  if (type === "warning") {
    icon = <TriangleAlertIcon aria-hidden="true" />
  }

  if (type === "error") {
    icon = <OctagonXIcon className="text-destructive" aria-hidden="true" />
  }

  if (type === "loading") {
    icon = <Loader2Icon className="animate-spin" aria-hidden="true" />
  }

  if (!icon) {
    return null
  }

  return (
    <span
      data-slot="toast-icon"
      className="shrink-0 [&_svg]:pointer-events-none [&_svg:not([class*='size-'])]:size-4"
    >
      {icon}
    </span>
  )
}

type SwipeDirection = "up" | "down" | "left" | "right"
const SWIPE_BY_POSITION: Record<ToastPosition, SwipeDirection[]> = {
  top: ["up", "right"],
  bottom: ["down", "right"],
}

const ToastPlacementContext = React.createContext<ToastPlacement | null>(null)

function useToastPlacement(): ToastPlacement {
  const placement = React.useContext(ToastPlacementContext)
  if (!placement) throw new Error("Toast placement is only available inside <Toaster>")
  return placement
}

/**
 * Tracks the last pressed control for mobile placement (design-spec.r1 rule 1)
 * and, below 768px, closes visible toasts when a submit button is pressed
 * (rule 4), before the form submits.
 */
function ToastPlacementProvider({ children }: { children: React.ReactNode }) {
  const { close } = ToastPrimitive.useToastManager()
  const isMobile = useIsMobile()
  const [placement] = React.useState(() => createToastPlacement())
  React.useEffect(
    () => placement.install(isMobile ? () => close() : undefined),
    [placement, isMobile, close]
  )

  return <ToastPlacementContext.Provider value={placement}>{children}</ToastPlacementContext.Provider>
}

/** The newest live toast decides the viewport's half; an empty viewport keeps the default. */
function usePlacedToasts() {
  const { toasts } = ToastPrimitive.useToastManager()
  const isMobile = useIsMobile()
  const placement = useToastPlacement()
  const placed = toasts.map((item) => ({ item, position: placement.positionFor(item.id, isMobile) }))
  const newest = placed.find(({ item }) => item.transitionStatus !== "ending") ?? placed[0]
  const viewportPosition: ToastPosition = newest?.position ?? (isMobile ? "top" : "bottom")
  return { placed, viewportPosition }
}

function PlacedToastViewport({ children }: { children: React.ReactNode }) {
  const { viewportPosition } = usePlacedToasts()
  return <ToastViewport data-position={viewportPosition}>{children}</ToastViewport>
}

function ToastList() {
  const { close } = ToastPrimitive.useToastManager()
  const placement = useToastPlacement()
  const { placed, viewportPosition } = usePlacedToasts()

  // Rule 3: one position at a time. Live toasts on the other half are superseded.
  const superseded = placed
    .filter(({ item, position }) => item.transitionStatus !== "ending" && position !== viewportPosition)
    .map(({ item }) => item.id)
    .join(" ")
  React.useEffect(() => {
    if (superseded) superseded.split(" ").forEach((id) => close(id))
  }, [superseded, close])

  const ids = placed.map(({ item }) => item.id).join(" ")
  React.useEffect(() => {
    placement.retain(ids ? ids.split(" ") : [])
  }, [ids, placement])

  // An exiting toast from the other half would be re-anchored inside the flipped viewport and
  // run its exit slide through the new toast (review CR-03, measured per frame). It fades in place instead.
  return placed.map(({ item, position }) => (
    <Toast
      key={item.id}
      toast={item}
      data-position={position}
      data-orphaned={item.transitionStatus === "ending" && position !== viewportPosition ? "" : undefined}
      className="data-orphaned:[transform:none]! data-orphaned:opacity-0! data-orphaned:[transition:opacity_150ms_cubic-bezier(0.25,1,0.5,1)]!"
      swipeDirection={SWIPE_BY_POSITION[position]}
    >
      <ToastContent>
        <ToastIcon type={item.type} />
        <div className="flex min-w-0 flex-1 flex-col gap-1">
          <ToastTitle />
          <ToastDescription />
        </div>
        <ToastAction />
        <ToastClose />
      </ToastContent>
    </Toast>
  ))
}

function Toaster({
  children,
  toastManager = toast,
  ...props
}: ToastPrimitive.Provider.Props) {
  return (
    <ToastProvider toastManager={toastManager} {...props}>
      <ToastPlacementProvider>
        {children}
        <ToastPortal>
          <PlacedToastViewport>
            <ToastList />
          </PlacedToastViewport>
        </ToastPortal>
      </ToastPlacementProvider>
    </ToastProvider>
  )
}

const createToastManager = ToastPrimitive.createToastManager
const useToastManager = ToastPrimitive.useToastManager

export {
  Toaster,
  Toast,
  ToastAction,
  ToastClose,
  ToastContent,
  ToastDescription,
  ToastPortal,
  ToastProvider,
  ToastTitle,
  ToastViewport,
  createToastManager,
  toast,
  useToastManager,
}
