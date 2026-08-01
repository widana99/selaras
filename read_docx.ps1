$word = New-Object -ComObject Word.Application
$word.Visible = $false
$doc = $word.Documents.Open("c:\Users\Lenovo\project\Manage-diri\Selaras_PRD.docx")
$text = $doc.Content.Text
$doc.Close()
$word.Quit()
Write-Output $text
