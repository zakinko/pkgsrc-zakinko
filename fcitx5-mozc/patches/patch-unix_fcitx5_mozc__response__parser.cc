$NetBSD$

Build against fcitx5 older than 5.1.9, which has no
CandidateWord::setComment(); pkgsrc has 5.1.7.  There the annotation
goes after the candidate text, as fcitx5-mozc did before it used
setComment().

--- unix/fcitx5/mozc_response_parser.cc.orig
+++ unix/fcitx5/mozc_response_parser.cc
@@ -88,7 +88,7 @@
   MozcCandidateWord(int id, std::string text, std::string comment,
                     MozcEngine* engine)
       : CandidateWord(Text(std::move(text))), id_(id), engine_(engine) {
-    setComment(Text(std::move(comment)));
+    SetComment<CandidateWord>(std::move(comment));
   }
 
   void select(InputContext* inputContext) const override {
@@ -97,6 +97,17 @@
   }
 
  private:
+  // CandidateWord::setComment() first appeared in fcitx5 5.1.9.  With an
+  // older fcitx5, put the comment after the text, as before it existed.
+  template <typename Base>
+  void SetComment(std::string comment) {
+    if constexpr (requires { this->Base::setComment(Text()); }) {
+      this->Base::setComment(Text(std::move(comment)));
+    } else if (!comment.empty()) {
+      setText(Text(text().toString() + " " + comment));
+    }
+  }
+
   int id_;
   MozcEngine* engine_;
 };
