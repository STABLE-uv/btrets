# the print method summarises the levels by broad group

    Code
      print(check_coverage(example_taxa))
    Output
      <btrets_coverage> 18 taxa, 580 combinations of taxon and trait; max_level = root
        phytoplankton      320 taxa x traits: species 188, genus 128, family 4
        bacterioplankton   no traits in the reference
        zooplankton        104 taxa x traits: species 6, genus 53, not estimable 45
        macroinvertebrate  114 taxa x traits: genus 63, family 38, order 10, not estimable 3
        fish               10 taxa x traits: species 10
        amphibian          32 taxa x traits: species 30, genus 2

---

    Code
      print(check_coverage(example_taxa, max_level = "genus"))
    Output
      <btrets_coverage> 18 taxa, 580 combinations of taxon and trait; max_level = genus
        phytoplankton      320 taxa x traits: species 188, genus 128, not estimable 4
        bacterioplankton   no traits in the reference
        zooplankton        104 taxa x traits: species 6, genus 53, not estimable 45
        macroinvertebrate  114 taxa x traits: genus 63, not estimable 51
        fish               10 taxa x traits: species 10
        amphibian          32 taxa x traits: species 30, genus 2

