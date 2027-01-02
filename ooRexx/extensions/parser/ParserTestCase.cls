/*----------------------------------------------------------------------------*/
/*                                                                            */
/* Copyright (c) 2024-2026 Josep Maria Blasco. All rights reserved.           */
/* Copyright (c) 2026 Rexx Language Association. All rights reserved.         */
/*                                                                            */
/* This program and the accompanying materials are made available under       */
/* the terms of the Common Public License v1.0 which accompanies this         */
/* distribution. A copy is also available at the following address:           */
/* https://www.oorexx.org/license.html                                        */
/*                                                                            */
/* Redistribution and use in source and binary forms, with or                 */
/* without modification, are permitted provided that the following            */
/* conditions are met:                                                        */
/*                                                                            */
/* Redistributions of source code must retain the above copyright             */
/* notice, this list of conditions and the following disclaimer.              */
/* Redistributions in binary form must reproduce the above copyright          */
/* notice, this list of conditions and the following disclaimer in            */
/* the documentation and/or other materials provided with the distribution.   */
/*                                                                            */
/* Neither the name of Rexx Language Association nor the names                */
/* of its contributors may be used to endorse or promote products             */
/* derived from this software without specific prior written permission.      */
/*                                                                            */
/* THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS        */
/* "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT          */
/* LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS          */
/* FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT   */
/* OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,      */
/* SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED   */
/* TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA,        */
/* OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY     */
/* OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING    */
/* NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS         */
/* SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.               */
/*                                                                            */
/*----------------------------------------------------------------------------*/
/******************************************************************************/
/*                                                                            */
/* ParserTestCase.cls - ooTestCase subclass for parser agreement tests        */
/* ==================================================================         */
/*                                                                            */
/* This program is part of the Rexx Parser package                            */
/* [See https://rexx.epbcn.com/rexx-parser/]                                  */
/*                                                                            */
/* Version history:                                                           */
/*                                                                            */
/* Date     Version Details                                                   */
/* -------- ------- --------------------------------------------------------- */
/* 20260316    0.5  First version                                             */
/* 20260926         The early checks EXPOSE and USELOCAL (98.992, 98.993)     */
/* 20260928         The early check PARSE (26.4: a positional pattern that is */
/*                  not a whole number)                                       */
/* 20261115         CATCH instead of SIGNAL ON SYNTAX (RFE #31; needs ooRexx  */
/*                  r13514 or later); ParserFailed, shared by parserOK and    */
/*                  parserOnly                                                */
/* 20261119         Messages from ERRORTEXT (r13480), not from                */
/*                  ANSI.ErrorText.cls, which is gone. The parser's errors    */
/*                  are the condition USER REXX.PARSER.ERROR (THROW, RFE      */
/*                  #31), with a Rexx.Parser.Error as ADDITIONAL              */
/* 20261121         Common Public License 1.0, and copyright also of the Rexx */
/*                  Language Association, as the rest of ooRexx (RFE #878)    */
/* 20270102         The condition is USER ParserError, not USER               */
/*                  REXX.PARSER.ERROR (bug #2377)                             */
/*                                                                            */
/******************************************************************************/

::Requires "ooTest.frm"
::Requires "parser.cls"

::Class ParserTestCase Subclass ooTestCase Public

/******************************************************************************/
/* parserError: verify that source produces a specific SYNTAX error, and      */
/* that the ooRexx interpreter and the Rexx Parser agree on error code        */
/* and message.                                                               */
/******************************************************************************/

::Method parserError
  Use Strict Arg code, source

  Parse Var code major"."minor
  major = major + 0
  minor = minor + 0
  If source~isA(.Array) Then
    label = code":" source[1]~substr(1, min(50, source[1]~length))~strip
  Else
    label = code":" source~substr(1, min(50, source~length))~strip

  options = .Array~of( (earlyCheck, (BIFs, SIGNAL, GUARD, EXPOSE, USELOCAL, LEAVE, ITERATE, PARSE)) )

  -- Step 1: Check the ooRexx interpreter
  Do
    .Package~new("Compiled", source)
    -- Interpreter did NOT trap — fail
    self~assertTrue(.False, label "— Expected SYNTAX" code "from interpreter")
    Return
  Catch co = Syntax
    interpreterCode       = co~code
    interpreterMessage    = co~message
    interpreterAdditional = co~additional
  End

  -- Step 2: Check the Rexx Parser
  Do
    .Rexx.Parser~new("", source, options)~package
    -- Parser did NOT trap — fail
    self~assertTrue(.False, label "— Expected SYNTAX" code "from parser")
    Return
  Catch co = User ParserError
    Nop
  Catch co = Syntax
    self~assertTrue(.False, -
      label "— Parser raised unexpected error" co~code":" co~errorText)
    Return
  End

  parserCode       = co~additional~code
  parserAdditional = co~additional~substitutions

  -- Check that both agree on the error code
  If interpreterCode \== parserCode Then Do
    self~assertTrue(.False, -
      label "— Codes differ: interpreter=" interpreterCode "parser=" parserCode)
    Return
  End

  -- Check that the code matches what was expected
  If parserCode \== major"."minor Then Do
    self~assertTrue(.False, -
      label "— Expected" major"."minor "got" parserCode)
    Return
  End

  -- Check that additional information matches
  If parserAdditional~items \== interpreterAdditional~items Then Do
    self~assertTrue(.False, -
      label "— Additional arrays differ:" -
      "interpreter=" interpreterAdditional~items -
      "parser=" parserAdditional~items)
    Return
  End

  -- Reconstruct parser message and compare
  message = ErrorText(major"."minor, parserAdditional)
  If message \== interpreterMessage Then Do
    self~assertTrue(.False, -
      label "— Messages differ: interpreter='" || interpreterMessage || -
      "' parser='" || message || "'")
    Return
  End

  -- All checks passed
  self~assertTrue(.True, label)

/******************************************************************************/
/* parserOK: verify that source compiles without error on both interpreter    */
/* and parser.                                                                */
/******************************************************************************/

::Method parserOK
  Use Strict Arg source, label = .Nil

  If label == .Nil Then Do
    If source~isA(.Array) Then
      label = "OK:" source[1]~substr(1, min(50, source[1]~length))~strip
    Else
      label = "OK:" source~substr(1, min(50, source~length))~strip
  End

  options = .Array~of( (earlyCheck, (BIFs, SIGNAL, GUARD, EXPOSE, USELOCAL, LEAVE, ITERATE, PARSE)) )

  -- Step 1: Check the ooRexx interpreter
  Do
    .Package~new("Compiled", source)
  Catch co = Syntax
    self~assertTrue(.False, -
      label "— Interpreter raised SYNTAX" co~code":" co~message)
    Return
  End

  -- Step 2: Check the Rexx Parser
  Do
    .Rexx.Parser~new("", source, options)~package
  Catch co = User ParserError
    self~ParserFailed(co, label)
    Return
  Catch co = Syntax
    self~ParserFailed(co, label)
    Return
  End

  -- Both OK
  self~assertTrue(.True, label)

/******************************************************************************/
/* parserOnly: verify that source parses without error (parser only, no       */
/* interpreter check). Use for regression tests where the code cannot be      */
/* executed (e.g., references to uninitialized variables, infinite loops,     */
/* interactive trace).                                                        */
/******************************************************************************/

::Method parserOnly
  Use Strict Arg source, label = .Nil

  If label == .Nil Then Do
    If source~isA(.Array) Then
      label = "OK:" source[1]~substr(1, min(50, source[1]~length))~strip
    Else
      label = "OK:" source~substr(1, min(50, source~length))~strip
  End

  options = .Array~of( (earlyCheck, (BIFs, SIGNAL, GUARD, EXPOSE, USELOCAL, LEAVE, ITERATE, PARSE)) )

  Do
    .Rexx.Parser~new("", source, options)~package
  Catch co = User ParserError
    self~ParserFailed(co, label)
    Return
  Catch co = Syntax
    self~ParserFailed(co, label)
    Return
  End

  self~assertTrue(.True, label)

/******************************************************************************/
/* ParserFailed: report a condition raised by the parser in parserOK or       */
/* parserOnly: a parse error (USER ParserError) with its own code and         */
/* message, or an unexpected error (SYNTAX) of the parser itself.             */
/******************************************************************************/

::Method ParserFailed Private
  Use Strict Arg co, label
  If co~condition == "USER PARSERERROR" Then Do
    error = co~additional
    self~assertTrue(.False, -
      label "— Parser raised SYNTAX" error~code":" error~message)
  End
  Else
    self~assertTrue(.False, -
      label "— Parser raised unexpected error" co~code":" co~errorText)
