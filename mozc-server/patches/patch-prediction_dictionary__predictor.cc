$NetBSD$

Pass log() a double.  On illumos the C++ <math.h> offers float, double and
long double overloads of log and nothing for integers, so log(size_t) is
ambiguous and the build stops.  The value was promoted to double anyway.

--- prediction/dictionary_predictor.cc.orig
+++ prediction/dictionary_predictor.cc
@@ -953,7 +953,8 @@
           candidate_key_len - candidate_lookup_key_len;
       // -500 * log(prob)
       // See also: mozc/converter/candidate_filter.cc
-      const int predictive_penalty = 500 * log(50 * predicted_key_len);
+      const int predictive_penalty =
+          500 * std::log(static_cast<double>(50 * predicted_key_len));
       cost += predictive_penalty;
       MOZC_WORD_LOG(result, "Predictive: ", cost);
     }
