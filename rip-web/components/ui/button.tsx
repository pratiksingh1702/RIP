import * as React from "react";
import { clsx, type ClassValue } from "clsx";

export function cn(...inputs: ClassValue[]) {
  return clsx(inputs);
}

export interface ButtonProps
  extends React.ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: "primary" | "secondary" | "outline" | "ghost";
  size?: "sm" | "md" | "lg";
  asChild?: boolean;
}

export const Button = React.forwardRef<HTMLButtonElement, ButtonProps>(
  ({ className, variant = "primary", size = "md", ...props }, ref) => {
    const variants = {
      primary:
        "bg-signal text-white hover:bg-signal-ink border border-signal shadow-xs active:translate-y-[1px]",
      secondary:
        "bg-paper-raised text-ink hover:bg-paper-sunken border border-line-strong hover:border-ink/20 shadow-xs",
      outline:
        "bg-transparent text-ink hover:bg-paper-sunken/60 border border-line",
      ghost:
        "bg-transparent text-ink hover:bg-paper-sunken/80 hover:text-signal",
    };

    const sizes = {
      sm: "h-8 px-3 text-xs rounded-sm gap-1.5",
      md: "h-10 px-4 text-sm rounded-sm gap-2",
      lg: "h-12 px-6 text-base rounded-sm gap-2.5",
    };

    return (
      <button
        ref={ref}
        className={cn(
          "inline-flex items-center justify-center font-sans font-medium transition-all duration-150 cursor-pointer disabled:opacity-50 disabled:pointer-events-none focus-visible:outline-2 focus-visible:outline-signal focus-visible:outline-offset-2",
          variants[variant],
          sizes[size],
          className
        )}
        {...props}
      />
    );
  }
);
Button.displayName = "Button";
