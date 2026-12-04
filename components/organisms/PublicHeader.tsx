'use client';

import Link from 'next/link';
import { useState } from 'react';
import { Button } from '@/components/ui/button';
import { Badge } from '@/components/ui/badge';
import { Menu, X, FileText } from 'lucide-react';
import { LanguageToggle } from '@/components/molecules/LanguageToggle';
import { useLanguage } from '@/contexts/LanguageContext';
import { cn } from '@/lib/utils';
import { Sheet, SheetContent, SheetHeader, SheetTitle, SheetTrigger } from '@/components/ui/sheet';
import { usePathname } from 'next/navigation';

export function PublicHeader() {
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const { t } = useLanguage();
  const pathname = usePathname();

  const navItems = [
    { href: '/participate', label: t('nav.participate') },
    { href: '/about', label: t('nav.about') },
    { href: '/contact', label: t('nav.contact') },
  ];

  const isActive = (href: string) => pathname.startsWith(href);

  return (
    <header className="sticky top-0 z-50 w-full border-b border-border/40 bg-background/80 backdrop-blur-md supports-[backdrop-filter]:bg-background/60">
      <div className="container flex h-16 items-center px-10 md:px-8">
        {/* Logo - Left */}
        <Link
          href="/"
          className="flex items-center gap-2 transition-opacity hover:opacity-80"
        >
          <FileText className="h-6 w-6 text-primary" aria-hidden="true" />
          <span className="text-xl font-bold">UshirikiHub</span>
        </Link>

        {/* Desktop Navigation - Center */}
        <nav 
          className="hidden md:flex items-center gap-2 absolute left-1/2 -translate-x-1/2" 
          aria-label={t('nav.main')}
        >
          {navItems.map((item) => (
            <Link
              key={item.href}
              href={item.href}
              className={cn(
                "px-4 py-2 text-sm font-medium transition-all rounded-full",
                "hover:bg-primary/10 hover:text-primary",
                "focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2",
                "min-h-[44px] flex items-center",
                isActive(item.href) 
                  ? "bg-primary/10 text-primary" 
                  : "text-muted-foreground"
              )}
            >
              {item.label}
            </Link>
          ))}
        </nav>

        {/* Right Section */}
        <div className="ml-auto flex items-center gap-4">
          <Link href="/beta" aria-label={t('beta.navTooltip')}>
            <Badge variant="warning" className="cursor-pointer font-bold tracking-widest text-xs px-2.5 py-0.5 rounded-full">
              {t('beta.tag')}
            </Badge>
          </Link>
          <LanguageToggle />

          {/* Mobile Menu */}
          <Sheet open={mobileMenuOpen} onOpenChange={setMobileMenuOpen}>
            <SheetTrigger asChild>
              <Button
                variant="ghost"
                size="icon"
                className="md:hidden min-h-[44px] min-w-[44px]"
                aria-label={t('nav.openMenu')}
              >
                <Menu className="h-5 w-5" aria-hidden="true" />
              </Button>
            </SheetTrigger>
            <SheetContent side="right">
              <SheetHeader>
                <SheetTitle>{t('nav.mobileMenu')}</SheetTitle>
              </SheetHeader>
              <nav className="mt-8 flex flex-col space-y-2">
                {navItems.map((item) => (
                  <Link
                    key={item.href}
                    href={item.href}
                    onClick={() => setMobileMenuOpen(false)}
                    className={cn(
                      "px-4 py-3 text-lg font-medium transition-colors rounded-lg",
                      "hover:bg-primary/10 hover:text-primary",
                      "min-h-[44px] flex items-center",
                      isActive(item.href)
                        ? "bg-primary/10 text-primary"
                        : "text-muted-foreground"
                    )}
                  >
                    {item.label}
                  </Link>
                ))}
                <Link
                  href="/beta"
                  onClick={() => setMobileMenuOpen(false)}
                  className="px-4 py-3 min-h-[44px] flex items-center gap-2 text-muted-foreground hover:text-primary"
                >
                  <Badge variant="warning" className="font-bold tracking-widest text-xs px-2.5 py-0.5 rounded-full">
                    {t('beta.tag')}
                  </Badge>
                  <span className="text-sm font-medium">{t('beta.pageTitle')}</span>
                </Link>
              </nav>
            </SheetContent>
          </Sheet>
        </div>
      </div>
    </header>
  );
}
