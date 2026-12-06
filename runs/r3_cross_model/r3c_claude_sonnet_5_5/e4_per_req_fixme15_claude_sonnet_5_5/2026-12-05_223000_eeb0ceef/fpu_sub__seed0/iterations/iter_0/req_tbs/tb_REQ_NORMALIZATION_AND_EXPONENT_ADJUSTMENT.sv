module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa = 0, opb = 0;
  reg [2:0] fpu_op = 3'b001;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  reg [55:0] e_diff;
  reg [10:0] e_exp;

  // Expected model (exp diff limited to 0/1, no sticky loss)
  task model(input [10:0] ea, input [51:0] ma, input [10:0] eb, input [51:0] mb);
    reg [10:0] el;
    reg [55:0] ml, ms, d;
    reg a_ge;
    integer lz, sh, i;
    reg found;
    begin
      a_ge = ({ea, ma} >= {eb, mb});
      if (a_ge) begin
        el = ea;
        ml = {(ea != 0), ma, 3'b000};
        ms = {(eb != 0), mb, 3'b000};
      end else begin
        el = eb;
        ml = {(eb != 0), mb, 3'b000};
        ms = {(ea != 0), ma, 3'b000};
      end
      if (ea != eb) ms = ms >> 1;
      d = ml - ms;
      lz = 0; found = 0;
      for (i = 55; i >= 0; i = i - 1) begin
        if (!found) begin
          if (d[i]) found = 1; else lz = lz + 1;
        end
      end
      if (lz > el) begin
        sh = el; e_exp = 0;
      end else begin
        sh = lz; e_exp = el - lz;
      end
      e_diff = d << sh;
    end
  endtask

  task run(input [10:0] ea, input [51:0] ma, input [10:0] eb, input [51:0] mb);
    integer k;
    begin
      model(ea, ma, eb, mb);
      @(negedge clk);
      opa = {1'b0, ea, ma};
      opb = {1'b0, eb, mb};
      enable = 1;
      for (k = 0; k < 6; k = k + 1) @(negedge clk);
      if (diff_2 !== e_diff)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] diff_2 got %h exp %h (ea=%h eb=%h ma=%h mb=%h)",
               diff_2, e_diff, ea, eb, ma, mb);
      if (exponent_2 !== e_exp)
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] exponent_2 got %h exp %h (ea=%h eb=%h ma=%h mb=%h)",
               exponent_2, e_exp, ea, eb, ma, mb);
    end
  endtask

  task both(input [10:0] ea, input [51:0] ma, input [10:0] eb, input [51:0] mb);
    begin
      run(ea, ma, eb, mb);
      run(eb, mb, ea, ma);
    end
  endtask

  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
    // normal_shift / shift_less_than_55: small shifts, large exponent
    both(11'h400, 52'h8000000000000, 11'h400, 52'h4000000000000); // lz small
    both(11'h400, 52'hC000000000000, 11'h400, 52'hB000000000000);
    both(11'h400, 52'h0000000000100, 11'h400, 52'h0000000000000); // lz ~44
    both(11'h400, 52'h0000000000001, 11'h400, 52'h0000000000000); // lz 52
    both(11'h401, 52'h0000000000000, 11'h400, 52'hFFFFFFFFFFFFF); // lz 53
    both(11'h300, 52'h0000010000000, 11'h2FF, 52'h0000000000000);
    both(11'h7FE, 52'h123456789ABCD, 11'h7FE, 52'h123456789ABCC);
    // shift_equals_exponent
    both(11'd52, 52'h1, 11'd52, 52'h0);
    both(11'd44, 52'h100, 11'd44, 52'h0);
    both(11'd10, 52'h0000000000000, 11'd9, 52'h0);
    // shift_exceeds_exponent
    both(11'd5, 52'h1, 11'd5, 52'h0);
    both(11'd1, 52'h1, 11'd1, 52'h0);
    both(11'd20, 52'h1, 11'd20, 52'h0);
    both(11'd30, 52'h0000000010000, 11'd30, 52'h0);
    both(11'd3, 52'h0000000000000, 11'd2, 52'hFFFFFFFFFFFFF);
    // shift just below exponent
    both(11'd53, 52'h1, 11'd53, 52'h0);
    both(11'd60, 52'h1, 11'd60, 52'h0);
    $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
    $finish;
  end
endmodule
