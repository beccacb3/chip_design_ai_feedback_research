module tb_REQ_XOR_FEEDBACK_UPDATE;
  reg BITVAL, Enable, CLK, RST;
  wire [6:0] CRC;
  reg [6:0] exp;
  integer i;
  reg inv;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  task chk(input [255:0] name);
    begin
      if (CRC !== exp)
        $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] %0s: got %b exp %b", name, CRC, exp);
    end
  endtask

  // Apply one input at negedge, update model, check after posedge
  task step(input b, input en, input [255:0] name);
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en; RST = 0;
      inv = b ^ exp[6];
      if (en) exp = {exp[5:3], exp[2]^inv, exp[1:0], inv};
      @(posedge CLK);
      #1;
      chk(name);
    end
  endtask

  task do_reset;
    begin
      @(negedge CLK);
      RST = 1; Enable = 0; BITVAL = 0;
      @(posedge CLK);
      #1;
      exp = 0;
      chk("reset");
      @(negedge CLK);
      RST = 0;
    end
  endtask

  // Reset, load a 1, shift zeros until MSB (model) is 1
  task load_msb;
    integer k;
    begin
      do_reset;
      step(1, 1, "load1");
      k = 0;
      while (exp[6] !== 1'b1 && k < 20) begin
        step(0, 1, "shift_to_msb");
        k = k + 1;
      end
      if (exp[6] !== 1'b1)
        $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] could not set MSB in model");
    end
  endtask

  initial begin
    RST = 0; Enable = 0; BITVAL = 0; exp = 0;
    do_reset;
    // feedback zero (MSB=0, BITVAL=0)
    step(0, 1, "feedback_zero");
    step(0, 1, "feedback_zero2");
    // feedback one from BITVAL
    step(1, 1, "feedback_one");
    step(1, 1, "feedback_one_b");
    step(0, 1, "feedback_zero_with_state");
    // feedback one from MSB (BITVAL=0, MSB=1)
    load_msb;
    step(0, 1, "one_from_msb");
    step(0, 1, "one_from_msb2");
    // feedback zero from both one (BITVAL=1, MSB=1)
    load_msb;
    step(1, 1, "zero_from_both_one");
    step(1, 1, "zero_from_both_one_b");
    // hold when disabled
    step(1, 0, "hold1");
    step(0, 0, "hold0");
    // random with enable mix
    for (i = 0; i < 300; i = i + 1)
      step($random, ($random & 3) != 0, "random");
    do_reset;
    for (i = 0; i < 300; i = i + 1)
      step($random, 1, "random_en");
    $display("PASS: [REQ_XOR_FEEDBACK_UPDATE]");
    $finish;
  end
endmodule
