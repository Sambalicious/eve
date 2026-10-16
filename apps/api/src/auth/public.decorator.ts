import { SetMetadata } from "@nestjs/common"

export const IS_PUBLIC = "auth:isPublic"

/** Marks a route that the global auth guard lets through without a session. */
export const Public = () => SetMetadata(IS_PUBLIC, true)
