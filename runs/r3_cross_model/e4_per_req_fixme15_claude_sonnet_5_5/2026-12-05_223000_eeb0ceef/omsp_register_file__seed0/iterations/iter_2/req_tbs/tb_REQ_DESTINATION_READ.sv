module tb_REQ_DESTINATION_READ;
  reg mclk = 0;
  reg puc;
  reg [3:0] alu_stat, alu_stat_wr;
  reg inst_bw;
  reg [15:0] inst_dest, inst_src, pc, reg_dest_val, reg_sp_val;
  reg reg_dest_wr, reg_pc_call, reg_sp_wr, reg_sr_wr, reg_sr_clr, reg_incr;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut (
    .cpuoff(cpuoff), .gie(gie), .oscoff(oscoff), .pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr), .reg_dest(reg_dest), .reg_src(reg_src),
    .scg1(scg1), .status(status), .alu_stat(alu_stat),
    .alu_stat_wr(alu_stat_wr), .inst_bw(inst_bw), .inst_dest(inst_dest),
    .inst_src(inst_src), .mclk(mclk), .pc(pc), .puc(puc),
    .reg_dest_val(reg_dest_val), .reg_dest_wr(reg_dest_wr),
    .reg_pc_call(reg_pc_call), .reg_sp_val(reg_sp_val),
    .reg_sp_wr(reg_sp_wr), .reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr), .reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  localparam [15:0] SR_MASK = 16'h01BF; // C,Z,N,GIE,CPUOFF,OSCOFF,SCG1,V

  reg [15:0] exp [0:15];
  integer i, k;
  reg [15:0] val;
  reg [15:0] tmp;

  // Check reg_dest for register n against the tracked expected value
  task chk(input integer n);
    begin
      inst_dest = 16'h1 << n;
      #1;
      if (n == 2) begin
        if (reg_dest[0] !== status[0] || reg_dest[1] !== status[1] ||
            reg_dest[2] !== status[2] || reg_dest[8] !== status[3] ||
            reg_dest[3] !== gie || reg_dest[4] !== cpuoff ||
            reg_dest[5] !== oscoff || reg_dest[7] !== scg1)
          $fatal(1, "FAIL: [REQ_DESTINATION_READ] r2 read inconsistent with flag outputs %h", reg_dest);
        tmp = reg_dest & SR_MASK;
        if (tmp !== (exp[2] & SR_MASK))
          $fatal(1, "FAIL: [REQ_DESTINATION_READ] r2 read %h exp %h", reg_dest, exp[2] & SR_MASK);
      end else if (reg_dest !== exp[n])
        $fatal(1, "FAIL: [REQ_DESTINATION_READ] r%0d read %h exp %h", n, reg_dest, exp[n]);
    end
  endtask

  // Write register n via legal destination write, update expected model
  task wr(input integer n, input [15:0] v);
    begin
      @(negedge mclk);
      inst_dest = 16'h1 << n;
      reg_dest_val = v;
      reg_dest_wr = 1;
      @(negedge mclk);
      reg_dest_wr = 0;
      if (n == 1) exp[n] = v & 16'hFFFE; // SP bit0 always 0
      else exp[n] = v;
    end
  endtask

  initial begin
    puc = 1; alu_stat = 0; alu_stat_wr = 0; inst_bw = 0; inst_dest = 0;
    inst_src = 0; pc = 16'h1234; reg_dest_val = 0; reg_sp_val = 0;
    reg_dest_wr = 0; reg_pc_call = 0; reg_sp_wr = 0; reg_sr_wr = 0;
    reg_sr_clr = 0; reg_incr = 0;
    for (i = 0; i < 16; i = i + 1) exp[i] = 16'h0000;
    repeat (3) @(negedge mclk);
    puc = 0;
    @(negedge mclk);

    // r0 follows pc
    for (i = 0; i < 6; i = i + 1) begin
      case (i)
        0: pc = 16'h0000;
        1: pc = 16'hFFFE;
        2: pc = 16'hA5A4;
        3: pc = 16'h5A5A;
        4: pc = 16'h0001;
        default: pc = 16'h8000;
      endcase
      exp[0] = pc;
      chk(0);
    end

    // Two patterns per register (r1, r3..r15), read back each time
    for (k = 0; k < 2; k = k + 1) begin
      for (i = 1; i < 16; i = i + 1) begin
        if (i != 2) begin
          val = (k == 0) ? (16'h1111 * i + 16'h0203 + i) : ~(16'h1111 * i + 16'h0203 + i);
          wr(i, val);
          chk(i);
        end
      end
      // all registers retain distinct values after the pass
      for (i = 0; i < 16; i = i + 1)
        if (i != 2) chk(i);
    end

    // r2 patterns
    for (k = 0; k < 4; k = k + 1) begin
      case (k)
        0: val = 16'h0108;
        1: val = 16'h00B7;
        2: val = 16'h0000;
        default: val = 16'h01BF;
      endcase
      wr(2, val);
      chk(2);
    end
    wr(2, 16'h0108);

    // Read all, forward then reverse
    pc = 16'hC0DE; exp[0] = pc;
    for (i = 0; i < 16; i = i + 1) chk(i);
    for (i = 15; i >= 0; i = i - 1) chk(i);

    // r0 still follows pc after other activity
    pc = 16'hBEEF; exp[0] = pc; chk(0);
    pc = 16'h0002; exp[0] = pc; chk(0);

    $display("PASS: [REQ_DESTINATION_READ]");
    $finish;
  end
endmodule
