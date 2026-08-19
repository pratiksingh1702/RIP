"use client";

import React from "react";
import { motion, useReducedMotion } from "framer-motion";

interface SectionWrapperProps {
  id?: string;
  children: React.ReactNode;
  className?: string;
  containerClassName?: string;
}

export function SectionWrapper({
  id,
  children,
  className = "",
  containerClassName = "",
}: SectionWrapperProps) {
  const shouldReduceMotion = useReducedMotion();

  return (
    <section
      id={id}
      className={`relative py-16 md:py-24 px-4 sm:px-6 lg:px-8 overflow-hidden ${className}`}
    >
      <motion.div
        initial={shouldReduceMotion ? { opacity: 1, y: 0 } : { opacity: 0, y: 14 }}
        whileInView={{ opacity: 1, y: 0 }}
        viewport={{ once: true, margin: "-10% 0px" }}
        transition={{ duration: 0.5, ease: [0.25, 1, 0.5, 1] }}
        className={`max-w-[1120px] mx-auto w-full ${containerClassName}`}
      >
        {children}
      </motion.div>
    </section>
  );
}
