module tb;
  reg BITVAL=0, Enable=0, CLK=0, RST=0;
  wire [6:0] CRC;
  reg [6:0] exp;
  integer i;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  always #5 CLK = ~CLK;

  task check(input [255:0] msg);
    begin
      if (CRC !== exp) begin
        $display("%0s: got %h exp %h", msg, CRC, exp);
        $fatal(1, "FAIL: CRC mismatch");
      end
    end
  endtask

  // apply one cycle: drive at negedge, check after posedge
  task cyc(input b, input en, input r);
    reg inv;
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en; RST = r;
      inv = b ^ exp[6];
      if (r) exp = 7'd0;
      else if (en) exp = {exp[5:4], exp[3], exp[2]^inv, exp[1:0], inv};
      @(posedge CLK);
      #1;
      check("cycle");
    end
  endtask

  initial begin
    // async reset with no clock edge relevance
    @(negedge CLK);
    RST = 1; #1;
    exp = 0;
    check("async reset");
    RST = 0;
    cyc(0,0,0);
    // single 1 bit then zeros
    cyc(1,1,0);
    for (i=0;i<10;i=i+1) cyc(0,1,0);
    // enable low holds state, with varying BITVAL
    for (i=0;i<6;i=i+1) cyc(i[0],0,0);
    // reset priority over enable
    cyc(1,1,1);
    check("rst prio");
    // all ones
    for (i=0;i<20;i=i+1) cyc(1,1,0);
    // async reset mid-cycle
    @(negedge CLK);
    RST = 1; #1; exp = 0;
    check("async reset mid");
    @(posedge CLK); #1;
    check("held in reset");
    RST = 0;
    // alternating
    for (i=0;i<20;i=i+1) cyc(i[0],1,0);
    // random
    for (i=0;i<2000;i=i+1)
      cyc($random, ($random % 4) != 0, ($random % 50) == 0);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
