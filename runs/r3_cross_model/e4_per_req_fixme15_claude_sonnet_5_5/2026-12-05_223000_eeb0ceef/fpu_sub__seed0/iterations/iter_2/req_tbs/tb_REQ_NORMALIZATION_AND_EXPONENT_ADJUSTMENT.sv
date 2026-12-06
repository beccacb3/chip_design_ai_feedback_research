module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa = 0, opb = 0;
  reg [2:0] fpu_op = 3'b001;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exp2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exp2));

  always #5 clk = ~clk;

  localparam HOLD = 16; // hold inputs so diff_shift_2 is valid
  integer shifted_cases = 0;
  integer clamped_cases = 0;
  integer exact_cases = 0;

  // Raw difference model (normal operands, right-aligned subtrahend)
  task model(input [10:0] ea, input [51:0] ma, input [10:0] eb, input [51:0] mb,
             output [55:0] d, output [10:0] el, output integer lz);
    reg [10:0] ed;
    reg [55:0] ml, ms;
    integer i;
    reg found;
    begin
      if ({ea, ma} >= {eb, mb}) begin
        el = ea; ed = ea - eb;
        ml = {1'b1, ma, 3'b000};
        ms = {1'b1, mb, 3'b000};
      end else begin
        el = eb; ed = eb - ea;
        ml = {1'b1, mb, 3'b000};
        ms = {1'b1, ma, 3'b000};
      end
      ms = ms >> ed;
      d = ml - ms;
      lz = 0; found = 0;
      for (i = 55; i >= 0; i = i - 1)
        if (!found) begin
          if (d[i]) found = 1; else lz = lz + 1;
        end
    end
  endtask

  // Apply operands, then check shift/exponent relationship
  task run(input [10:0] ea, input [51:0] ma, input [10:0] eb, input [51:0] mb);
    reg [55:0] d, exp_d;
    reg [10:0] el;
    integer lz, k, s;
    begin
      model(ea, ma, eb, mb, d, el, lz);
      @(negedge clk);
      opa = {1'b0, ea, ma};
      opb = {1'b0, eb, mb};
      enable = 1;
      for (k = 0; k < HOLD; k = k + 1) @(negedge clk);
      if (^exp2 === 1'bx || ^diff_2 === 1'bx)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] X on outputs (ea=%h eb=%h ma=%h mb=%h)", ea, eb, ma, mb);
      // exponent must be large exponent minus a shift (never above large exp)
      if (exp2 > el)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] exponent_2 %h exceeds larger exponent %h (ea=%h eb=%h ma=%h mb=%h)",
               exp2, el, ea, eb, ma, mb);
      s = el - exp2;
      if (s > 55)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] implied shift %0d > 55 (ea=%h eb=%h)", s, ea, eb);
      // shift never exceeds what is needed to normalize (or the exponent)
      if (s > lz && s > 0 && !(exp2 == 0))
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] shift %0d exceeds leading zeros %0d (ea=%h eb=%h ma=%h mb=%h)",
               s, lz, ea, eb, ma, mb);
      // clamp case: shift limited by exponent, exponent zero
      if (lz > el) begin
        if (exp2 !== 11'd0)
          $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] shift exceeds exponent but exponent_2=%h not 0 (ea=%h eb=%h ma=%h mb=%h)",
                 exp2, ea, eb, ma, mb);
        clamped_cases = clamped_cases + 1;
      end
      if (lz == el) exact_cases = exact_cases + 1;
      // result must be diff shifted left by implied shift
      exp_d = d << s;
      if (diff_2 !== exp_d)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] diff_2 got %h exp %h (shift=%0d exp2=%h ea=%h eb=%h ma=%h mb=%h)",
               diff_2, exp_d, s, exp2, ea, eb, ma, mb);
      // normalization must occur when possible
      if (lz > 0 && el > 0 && s == 0)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no normalization shift applied (lz=%0d ea=%h eb=%h ma=%h mb=%h)",
               lz, ea, eb, ma, mb);
      if (s > 0) shifted_cases = shifted_cases + 1;
    end
  endtask

  task both(input [10:0] ea, input [51:0] ma, input [10:0] eb, input [51:0] mb);
    begin
      run(ea, ma, eb, mb);
      run(eb, mb, ea, ma);
    end
  endtask

  initial begin
    repeat (4) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    // normal_shift / shift_less_than_55
    both(11'h400, 52'h8000000000000, 11'h400, 52'h4000000000000);
    both(11'h400, 52'hC000000000000, 11'h400, 52'hB000000000000);
    both(11'h400, 52'h0000000000100, 11'h400, 52'h0000000000000);
    both(11'h400, 52'h0000000000001, 11'h400, 52'h0000000000000);
    both(11'h401, 52'h0000000000000, 11'h400, 52'hFFFFFFFFFFFFF);
    both(11'h300, 52'h0000010000000, 11'h2FF, 52'h0000000000000);
    both(11'h7FE, 52'h123456789ABCD, 11'h7FE, 52'h123456789ABCC);
    // shift_equals_exponent
    both(11'd52, 52'h1, 11'd52, 52'h0);
    both(11'd44, 52'h100, 11'd44, 52'h0);
    both(11'd10, 52'h0, 11'd9, 52'h0);
    // shift_exceeds_exponent
    both(11'd5, 52'h1, 11'd5, 52'h0);
    both(11'd1, 52'h1, 11'd1, 52'h0);
    both(11'd20, 52'h1, 11'd20, 52'h0);
    both(11'd30, 52'h0000000010000, 11'd30, 52'h0);
    both(11'd3, 52'h0, 11'd2, 52'hFFFFFFFFFFFFF);
    // large shifts near 52..55
    both(11'd53, 52'h1, 11'd53, 52'h0);
    both(11'd60, 52'h1, 11'd60, 52'h0);
    both(11'd54, 52'h1, 11'd54, 52'h0);
    both(11'd55, 52'h1, 11'd55, 52'h0);
    both(11'd200, 52'h1, 11'd200, 52'h0);
    if (shifted_cases == 0)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no normalization shifts observed");
    if (clamped_cases == 0)
      $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no shift-exceeds-exponent case exercised");
    $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
    $finish;
  end
endmodule
