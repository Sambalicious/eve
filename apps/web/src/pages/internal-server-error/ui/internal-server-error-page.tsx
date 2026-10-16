
import { Button } from "@/shared/ui/button"
import { useNavigate } from "react-router-dom"

export function InternalServerErrorPage() {
  const navigate = useNavigate()

  return (
    <div className="mx-auto flex min-h-dvh flex-col items-center justify-center gap-8 p-8 md:gap-12 md:p-16">
      <div className="text-center">
        <h1 className="mb-4 text-3xl font-bold">500</h1>
        <h2 className="mb-3 text-2xl font-semibold">Internal Server Error</h2>
        <p>
          Something went wrong on our end. We're working to fix the issue.
          Please try again later.
        </p>
        <div className="mt-6 flex items-center justify-center gap-4 md:mt-8">
          <Button
            className="cursor-pointer"
            onClick={() => navigate("/dashboard")}
          >
            Go Back Home
          </Button>
        </div>
      </div>
    </div>
  )
}
