import { LogOut } from "lucide-react"

import { DropdownMenuItem } from "@/shared/ui/dropdown-menu"
import { useSignOut } from "../model/use-sign-out"

/** "Sign out" entry for the account menu. */
export function SignOutMenuItem() {
  const { signOut, isSigningOut } = useSignOut()

  return (
    <DropdownMenuItem
      className="cursor-pointer"
      disabled={isSigningOut}
      onClick={signOut}
    >
      <LogOut aria-hidden="true" />
      Sign out
    </DropdownMenuItem>
  )
}
