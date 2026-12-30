#!/usr/bin/env perl

# Rewrite a Clang depfile so a deleted Logos intermediate is recorded as the
# original source. Missing depfiles are ignored so USE_DEPS=0 still builds.

use strict;
use warnings;
use File::Spec;

my ($old, $depfile, $new) = @ARGV;
exit 0 unless defined $depfile && -f $depfile;

open my $fh, '<', $depfile or exit 0;
local $/;
my $text = <$fh>;
close $fh;

my $oldabs = File::Spec->rel2abs($old);
my $replacement = $new;
$replacement =~ s/\\/\\\\/g;
$replacement =~ s/\$/\\\$/g;
$text =~ s/\Q$oldabs\E/$replacement/g;
$text =~ s/\Q$old\E/$replacement/g;

open $fh, '>', $depfile or die "$depfile: $!\n";
print {$fh} $text;
