# Why the pieces touch

Norte and [uxmessy.com](https://uxmessy.com) are built from rounded blocks that touch. It looks like a bento grid. The difference is the notch: the small bite where two rounded corners meet.

![Three layouts: boxes apart read as three things, boxes that touch read as one thing with parts, and one merged box has no parts.](images/pieces.svg)

**The idea:** touching says "this is one topic". The notch says "and these are its parts". You should see both before you read a word.

## What research supports

| What we do | Why | How sure |
|---|---|---|
| Put one topic inside one block. | We group things that sit in the same area. This is called common region ([Palmer 1992](https://palmerlab.berkeley.edu/pdf/Palmer.pdf)). | Established |
| Let the parts of a topic touch. | We group things that share a border, like the head and the handle of a hammer ([Palmer and Rock 1994](https://link.springer.com/content/pdf/10.3758/BF03200760.pdf)). | Established |
| Keep a notch where they meet. | We tend to split a shape into parts where its outline goes inwards ([Hoffman and Richards 1984](https://sites.socsci.uci.edu/~ddhoff/PartsOfRecog.pdf)). | Established for shapes. **Our step** to screens |
| Make regions and relations clear. | It is advice from the W3C for people with cognitive and learning disabilities ([page structure](https://www.w3.org/WAI/WCAG2/supplemental/patterns/o2p03-page-structure)). | Guidance |

## What we don't know

- **Nobody has tested the notch on a screen, as far as we found.** Using it to show parts is our idea, not a finding.
- **We can't say it helps ADHD, autism or dyslexia.** The studies above are about vision in general.
- In autism, a review of 56 studies found that seeing the whole can take longer, not that it is missing ([Van der Hallen 2015](https://pubmed.ncbi.nlm.nih.gov/25420221/)). So shape should never be the only sign: every block also has a title.

## The rules

1. **Touching means the same topic. A gap means a new one.** If everything touches, nothing is grouped.
2. **One block, one colour that stands out.** It marks where you are, or the main action. Two of them cancel each other.
3. **Shape says what goes together. Tone says what you can press.** The lightest tone (or, in the dark look, the brightest teal) is only for things you can press. Information never uses it. The main action and the place you are in use the strongest colour. Fields where you type have an outline.
4. **Six pieces or so in a block.** After that, split it. This number is our judgement.
5. **Every block has a title in words.** Shape helps, words decide.
6. **The order still makes sense without the shapes,** in a screen reader or on a phone.

## How we could test it

Show the same page three ways: apart, touching, merged. Ask people to find one thing, and then to say which parts belong together. Measure time, mistakes, and how sure they felt. Include people with and without ADHD, autism and dyslexia. Decide what would prove us wrong before we start.

If touching is not faster or clearer than apart, it is only a style, and we will say so here.
