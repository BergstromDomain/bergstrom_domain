# Manual testing of Import and Export feature

## Chronicle App
### Look and feel of downloaded PDF
* Signed in as 'admin@bergstromdomain.com'
* Browse Blog Posts >> ... Navigated to
  http://localhost:3000/blog-posts/getting-better-with-microsoft-office
* Download PDF and compared with blog post 
  @tmp/screenshots/ExportedPDF_-_1.png

* No link or reference back to BergstromDomain on the PDF - To be added as a footer on each page
* Comments and Reactions are missing
  * Add to sub header block on PDF
  * Add a comment section at the bottom of the PDF with all comments
  * Add a ToDo to add a toggle switch when downloading allowing the user to exclude comments when downloading
* The blog post text area is only half width - Add a ToDo for the Chronicle app, this does not need to be resolved for the import and export feature
* This does however make the export look strange since it's using the same line breaks ("...not because" on row 1 in the blog post)


### Eager loading
* Download Blog Posts
* Eager Loading detected, Add a ToDo for the Chronicle app to resolve this

user: nik
AVOID eager loading detected
  BlogPost => [:likes]
  Remove from your query: .includes([:likes])
Call stack
  /home/nik/src/rails/bergstrom_domain/app/controllers/concerns/blog_post_filterable.rb:14:in 'BlogPostFilterable#compute_filtered_blog_posts'
  /home/nik/src/rails/bergstrom_domain/app/controllers/blog_exports_controller.rb:10:in 'BlogExportsController#index'


### Download PDFs
* Filtered out 2 posts
* Download PDFs
  * ZIP file name is good
  * Included file names are good
  * Minor issue PDF icon:
    * @tmp/screenshots/ExportedPDF_-_1.png
    * "Getting_Better_With_Microsoft_Office.pdf" downloaded individual but "Laws_of_Motion.pdf" and "Universal_Gravitation.pdf" were downloaded as part of the zip file.
    * Note that the are showing different PDF icons indicating that the formats are slightly different. * * * Once extracted, I can see that they  show a preview of the document so I guess that this is as expected - Nothing to fix
  * The file @tmp/Universal_Gravitation.pdf does not display "The inverse-square law" image


### Download CSV
* Filtered out 2 posts
* Download CSV
* File name to be updated to align with the ZIP file
  * Current filename blog_posts_export_2026-10-10.csv"
  * New file name "BergstromDomain_Chronicle_2026-10-10.csv"
* Update functionality
  * The actual CSV file is fine but change the output to be
    1) A tar file as below, 
.
├── csv
│   ├── Chronicle_2026-10-10.csv
├── images
│   ├── main_image.png
│   ├── thumbnail.png
│   ├── image_1.png
│   ├── image_2.png


