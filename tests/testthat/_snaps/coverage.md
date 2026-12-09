# the print method summarises the levels by broad group

    Code
      print(check_coverage(example_taxa))
    Output
      <btrets_coverage> 16 taxa, 195 combinations of taxon and trait; max_level = family
        phytoplankton      95 taxa x traits: species 55, genus 38, family 2
        zooplankton        40 taxa x traits: genus 40
        macroinvertebrate  60 taxa x traits: genus 30, family 20, not estimable 10
        fish               no traits in the reference

---

    Code
      print(check_coverage(example_taxa, max_level = "genus"))
    Output
      <btrets_coverage> 16 taxa, 195 combinations of taxon and trait; max_level = genus
        phytoplankton      95 taxa x traits: species 55, genus 38, not estimable 2
        zooplankton        40 taxa x traits: genus 40
        macroinvertebrate  60 taxa x traits: genus 30, not estimable 30
        fish               no traits in the reference

