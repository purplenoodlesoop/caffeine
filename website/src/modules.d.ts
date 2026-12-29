declare module "*.md" {
  export const meta: { readonly [key: string]: string };
  export const html: string;
}

declare module "*.dart?sample" {
  const html: string;
  export default html;
}

declare module "*/gen/bar.js";
