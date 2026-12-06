module tb_REQ_OPERAND_COMPARISON;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=1;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
              .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));

  always #5 clk=~clk;

  task run(input [10:0] ea, input [51:0] ma, input [10:0] eb, input [51:0] mb,
           input exp_sign, input [255:0] name);
    integer i;
    begin
      @(negedge clk);
      opa = {1'b0, ea, ma};
      opb = {1'b0, eb, mb};
      fpu_op = 3'd1;
      enable = 1;
      for (i=0;i<6;i=i+1) @(negedge clk);
      if (^{sign,diff_2,exponent_2} === 1'bx)
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] X on outputs");
      if (sign !== exp_sign)
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] sign mismatch %0s", name);
      if (exponent_2 > ((ea > eb) ? ea : eb))
        $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] exponent too large %0s", name);
    end
  endtask

  initial begin
    repeat(3) @(negedge clk);
    rst = 0;
    run(11'h400, 52'h0,  11'h3FF, 52'hF, 1'b0, "exp_a_greater");
    run(11'h400, 52'h5,  11'h400, 52'h5, 1'b0, "all_equal");
    run(11'h3FE, 52'hF,  11'h400, 52'h1, 1'b1, "exp_a_less");
    run(11'h400, 52'h9,  11'h400, 52'h3, 1'b0, "mant_a_greater");
    run(11'h400, 52'h3,  11'h400, 52'h9, 1'b1, "mant_a_less");
    run(11'h7FE, 52'h0,  11'h001, 52'hFFFFF, 1'b0, "big_exp_a_greater");
    run(11'h001, 52'hFFFFF, 11'h7FE, 52'h0, 1'b1, "big_exp_a_less");
    $display("PASS: [REQ_OPERAND_COMPARISON]");
    $finish;
  end
endmodule
