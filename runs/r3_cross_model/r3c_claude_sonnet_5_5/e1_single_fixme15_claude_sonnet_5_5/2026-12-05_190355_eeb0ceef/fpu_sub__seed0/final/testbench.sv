module tb;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=3'd1;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;
  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),.fpu_op(fpu_op),
              .sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));
  always #5 clk=~clk;

  integer i, k;
  reg [63:0] a, b;
  reg [31:0] r1, r2, r3;
  reg [10:0] ea, eb;
  reg [51:0] ma, mb;
  reg [55:0] p_d; reg [10:0] p_e; reg p_s;

  task apply(input [63:0] x, input [63:0] y);
    begin
      @(negedge clk);
      opa=x; opb=y; enable=1;
      repeat(10) @(negedge clk);
    end
  endtask

  task chk_x(input [63:0] x, input [63:0] y);
    begin
      if ((^{sign,diff_2,exponent_2}) === 1'bx)
        $fatal(1,"FAIL: X on outputs a=%h b=%h", x, y);
    end
  endtask

  task check(input [63:0] x, input [63:0] y);
    reg [62:0] mx, my;
    reg exp_sign, clear;
    integer dx, dy;
    begin
      chk_x(x,y);
      // stability: outputs unchanged after another cycles
      p_d=diff_2; p_e=exponent_2; p_s=sign;
      @(negedge clk);
      if (p_d!==diff_2 || p_e!==exponent_2 || p_s!==sign)
        $fatal(1,"FAIL: outputs unstable for constant inputs a=%h b=%h", x, y);
      mx = x[62:0]; my = y[62:0];
      if (mx == my) begin
        if (diff_2 !== 56'd0)
          $fatal(1,"FAIL: equal operands gave nonzero diff a=%h b=%h diff=%h", x, y, diff_2);
      end else begin
        dx = x[62:52]; dy = y[62:52];
        exp_sign = (mx < my);
        clear = (dx != dy) || (mx > my ? (mx-my) : (my-mx)) > 63'd16;
        if (clear && x[62:52] != 0 && y[62:52] != 0) begin
          if (diff_2 === 56'd0)
            $fatal(1,"FAIL: zero diff for clearly different operands a=%h b=%h", x, y);
          if (sign !== exp_sign)
            $fatal(1,"FAIL: wrong sign a=%h b=%h sign=%b", x, y, sign);
          if (diff_2[55] !== 1'b1 && exponent_2 > 1)
            $fatal(1,"FAIL: result not normalized a=%h b=%h diff=%h exp=%0d", x, y, diff_2, exponent_2);
        end
        // exponent of result must not exceed larger input exponent
        if (exponent_2 > ((dx>dy)?dx:dy) + 1)
          $fatal(1,"FAIL: result exponent too large a=%h b=%h exp=%0d", x, y, exponent_2);
      end
    end
  endtask

  task run(input [63:0] x, input [63:0] y);
    begin
      apply(x,y);
      check(x,y);
    end
  endtask

  initial begin
    repeat(3) @(negedge clk);
    rst=0;

    run(64'h4000000000000000, 64'h4000000000000000);
    run(64'h4000000000000000, 64'h3FF0000000000000);
    run(64'h3FF8000000000000, 64'h3FF0000000000000);
    run(64'h3FF0000000000000, 64'h4000000000000000);
    run(64'h4008000000000000, 64'h0);
    run(64'h0, 64'h4008000000000000);
    run(64'h0, 64'h0);
    run(64'h4400000000000000, 64'h3FF0000000000000);
    run(64'h3FF0000000000000, 64'h4400000000000000);
    run(64'h000FFFFFFFFFFFFF, 64'h0000000000000001);
    run(64'h0000000000000001, 64'h000FFFFFFFFFFFFF);
    run(64'h0010000000000000, 64'h000FFFFFFFFFFFFF);
    run(64'h000FFFFFFFFFFFFF, 64'h0010000000000000);
    run(64'h3FF0000000000001, 64'h3FF0000000000000);
    run(64'h3FF0000000000000, 64'h3FEFFFFFFFFFFFFF);

    for (i=0;i<100;i=i+1) begin
      r1 = $random; r2 = $random; r3 = $random;
      ma = {r1[19:0], r2};
      mb = {r3[19:0], r1};
      k = r3[27:22] % 40;
      ea = 11'd1100;
      eb = 11'd1100 - k[10:0];
      a = {1'b0, ea, ma};
      b = {1'b0, eb, mb};
      run(a,b);
      run(b,a);
      b = {1'b0, ea, mb};
      run(a,b);
      run(b,a);
    end

    @(negedge clk); rst=1;
    repeat(3) @(negedge clk);
    chk_x(64'd0,64'd0);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
