module tb_REQ_RESET;
  reg clk = 0;
  reg rst, enable;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  task check_zero(input [255:0] tag);
    begin
      if (sign !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] sign not zero (%0s)", tag);
      if (diff_2 !== 56'd0) $fatal(1, "FAIL: [REQ_RESET] diff_2 not zero (%0s): %h", tag, diff_2);
      if (exponent_2 !== 11'd0) $fatal(1, "FAIL: [REQ_RESET] exponent_2 not zero (%0s): %h", tag, exponent_2);
    end
  endtask

  task run_ops(input integer n);
    integer i;
    begin
      for (i = 0; i < n; i = i + 1) begin
        @(negedge clk);
        opa = {$random, $random};
        opb = {$random, $random};
        opa[62:52] = 11'h400 + i;
        opb[62:52] = 11'h3fe + i;
        fpu_op = 3'd1;
      end
    end
  endtask

  task do_reset(input en, input [255:0] tag);
    integer k;
    begin
      @(negedge clk);
      rst = 1;
      enable = en;
      for (k = 0; k < 5; k = k + 1) begin
        @(negedge clk);
        opa = {$random, $random};
        opb = {$random, $random};
        if (k >= 3) check_zero(tag);
      end
    end
  endtask

  integer r;
  initial begin
    rst = 1; enable = 0; opa = 0; opb = 0; fpu_op = 0;
    repeat (4) @(negedge clk);
    check_zero("initial reset");
    for (r = 0; r < 3; r = r + 1) begin
      rst = 0; enable = 1;
      run_ops(8);
      do_reset(0, "reset enable low");
      rst = 0; enable = 1;
      run_ops(8);
      do_reset(1, "reset enable high");
      // release reset with enable low; outputs should remain cleared of old data
      @(negedge clk);
      rst = 0; enable = 0;
    end
    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule
