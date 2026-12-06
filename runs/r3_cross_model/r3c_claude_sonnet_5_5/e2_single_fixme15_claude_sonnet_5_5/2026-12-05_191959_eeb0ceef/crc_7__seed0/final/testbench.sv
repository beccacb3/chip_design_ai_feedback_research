`timescale 1ns/1ps
module tb;
  reg BITVAL, Enable, CLK, RST;
  wire [6:0] CRC;
  reg [6:0] exp;
  integer i, k;
  reg rb;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  function [6:0] nxt(input [6:0] c, input b);
    reg inv;
    reg [6:0] n;
    begin
      inv = b ^ c[6];
      n[0] = inv;
      n[1] = c[0];
      n[2] = c[1];
      n[3] = c[2] ^ inv;
      n[4] = c[3];
      n[5] = c[4];
      n[6] = c[5];
      nxt = n;
    end
  endfunction

  task chk(input [255:0] tag);
    begin
      if (CRC !== exp)
        $fatal(1, "FAIL: %0s CRC=%h expected=%h", tag, CRC, exp);
    end
  endtask

  // one clock cycle; stimulus applied at negedge, checked after posedge
  task step(input b, input en);
    reg [6:0] prev;
    reg inv_i;
    begin
      prev = exp;
      @(negedge CLK);
      BITVAL = b; Enable = en; RST = 0;
      @(posedge CLK);
      #1;
      if (en) begin
        inv_i = b ^ prev[6];
        exp = nxt(prev, b);
        if (CRC[0] !== inv_i)
          $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] CRC[0]=inv prev=%h b=%b got=%h", prev, b, CRC);
        if (CRC[3] !== (prev[2] ^ inv_i))
          $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] CRC[3]=CRC[2]^inv prev=%h b=%b got=%h", prev, b, CRC);
        if (CRC[6:4] !== prev[5:3])
          $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] upper shift prev=%h got=%h", prev, CRC);
        if (CRC[2:1] !== prev[1:0])
          $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] lower shift prev=%h got=%h", prev, CRC);
      end else begin
        if (CRC !== prev)
          $fatal(1, "FAIL: [REQ_ENABLE_GATING] changed while disabled prev=%h got=%h", prev, CRC);
      end
      chk("[REQ_SHIFT_OPERATION] model compare");
    end
  endtask

  // reset with given BITVAL/Enable; releases with Enable=0 so no unmodelled update
  task do_reset(input b, input en);
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en;
      RST = 1;
      #1;
      exp = 0;
      chk("[REQ_ASYNC_RESET] async clear");
      @(posedge CLK);
      #1;
      chk("[REQ_ASYNC_RESET] held in reset");
      @(negedge CLK);
      Enable = 0;
      RST = 0;
    end
  endtask

  initial begin
    BITVAL = 0; Enable = 0; RST = 1; exp = 0;
    @(posedge CLK);
    #1;
    chk("[REQ_ASYNC_RESET] initial");
    @(negedge CLK); RST = 0;

    // zero stays zero
    step(0, 1);
    if (CRC !== 7'b0000000) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] zero stays zero");
    // msb 0, bit 1 -> inv=1: bits 0 and 3 set
    step(1, 1);
    if (CRC !== 7'b0001001) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] msb0 bit1 expected 0001001");
    step(0, 1);
    if (CRC !== 7'b0010010) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] shift 1");
    step(0, 1);
    if (CRC !== 7'b0100100) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] shift 2");
    step(0, 1);
    if (CRC !== 7'b1001000) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] shift 3 (msb set)");

    // gating with nonzero CRC, both bit values
    for (i = 0; i < 4; i = i + 1) begin
      rb = i[0];
      step(rb, 0);
      chk("[REQ_ENABLE_GATING] hold");
    end
    step(1, 0);
    step(0, 0);

    // MSB=1 with BITVAL=1 (inv=0) then BITVAL=0
    step(1, 1);
    if (CRC[0] !== 1'b0) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] msb1 bit1 inv=0");
    step(0, 1);

    for (i = 0; i < 8; i = i + 1) step(1, 1);

    // random sequence with gating
    for (i = 0; i < 300; i = i + 1) begin
      rb = $random;
      step(rb, 1);
      if (i % 7 == 0) begin
        rb = $random;
        step(rb, 0);
      end
    end

    // explicit four feedback combos
    begin : combos
      integer m, bv;
      for (m = 0; m < 2; m = m + 1)
        for (bv = 0; bv < 2; bv = bv + 1) begin
          do_reset(0, 0);
          if (m == 1) begin
            step(1, 1);
            k = 0;
            while (exp[6] !== 1'b1 && k < 20) begin
              step(0, 1);
              k = k + 1;
            end
            if (exp[6] !== 1'b1)
              $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] could not reach MSB=1");
            if (CRC[6] !== 1'b1)
              $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] DUT MSB not set");
          end else begin
            if (CRC[6] !== 1'b0)
              $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] MSB expected 0");
          end
          rb = bv[0];
          step(rb, 1);
          if (CRC[0] !== (rb ^ (m == 1)))
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] inv m=%0d bv=%0d", m, bv);
        end
    end

    // reset variants with nonzero CRC
    step(1, 1); step(1, 1);
    do_reset(0, 0);
    step(1, 1); step(0, 1);
    do_reset(0, 1);
    step(1, 1); step(1, 1);
    do_reset(1, 1);
    step(1, 1);
    do_reset(1, 0);

    // mid-cycle async reset
    step(1, 1); step(1, 1);
    @(negedge CLK);
    Enable = 1; BITVAL = 1;
    #1 RST = 1;
    #1;
    exp = 0;
    chk("[REQ_ASYNC_RESET] mid-cycle");
    @(negedge CLK);
    Enable = 0; RST = 0;
    chk("[REQ_ASYNC_RESET] mid-cycle held");
    step(1, 1);
    if (CRC !== 7'b0001001) $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] after reset");

    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
