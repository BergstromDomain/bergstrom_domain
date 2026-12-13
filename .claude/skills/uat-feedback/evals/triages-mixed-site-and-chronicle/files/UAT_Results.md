# Gary Guest
## Top Navbar
* 'Sign In' button 				Functionality working as expected			PASS
* 'Home' button 				Functionality working as expected			PASS
* 'Apps' menu 					Apps available apps sorted alphabetically		PASS
  * Chronicle
  * Cookbook
  * Occasions
* 'Info' menu					Info available in expected order			FAILED
  * About
  * User Guide					Add a 'User Guide' page 
  * Contact


## Footer
* Layout					Previous tests found a display bug
                                                Ensure that the footer and left nav bar dont overlap	FAILED
* Data                                          Unable to test some of the data at the moment		BLOCKED

## Home page
* Design					Not happy with the image nor the guide lines		REWORK
* Text						To be updated as well					REWORK

## About page
* Layout					Change title to 'About Me' for consistency		REWORK
* Professional block											REWORK
  * photo + paragraph + LinkedIn link + 'Dossier' link once that app is developed
* Personal block											REWORK
  * photo + paragraph
* BergstromDomain 
  * Image + Reword + GitHub link + Blog posts links							REWORK
  
## Chronicle app
### Landing page
* Image is great
* Update text in 'Draft to Publish' block, replace 'like' with 'react'
* Rewrite the text 'Guest visitors see publicly available posts; signed-in users get more, following the same contacts and classification rules as the rest of the site.'
  * Remove 'following the same contacts and classification rules as the rest of the site.' and write something about content creators can decide who to share their posts with, only themself, friends and family or public
  
### Browse Blog Posts
* Change the terrocotta font across the site
* Summary, update the logic so that it writes the last word and dont cut in the middle. Increase the number of characters in the summary by 25%
* Eager loading detected when clicking on a post


### Show Blog Posts
* Page Header - Change to left aligned

* Category 	Change the link to a filtered view showing all posts for that category
  * blog-post-categories/education-learning
  * blog-posts/filter?mode=basic&category_id=education-learning&subject=&topic=&author_id=&created=&published=&query=
* Author	Add a link to a filtered view showing all posts for that author
* Swap Comments and Reactions so that it aligns with the order when browsing

* After adding/changing/deleting reaction, dont scroll to the top
* After adding/changing/deleting reaction, dont scroll to the top, the user wants to see his comment

* Downloaded PDF
