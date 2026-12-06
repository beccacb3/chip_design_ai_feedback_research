module tb_REQ_SOURCE_READ;
  reg mclk = 0;
  reg puc;
  reg [3:0] alu_stat, alu_stat_wr;
  reg inst_bw;
  reg [15:0] inst_dest, inst_src, pc, reg_dest_val, reg_sp_val;
  reg reg_dest_wr, reg_pc_call, reg_sp_wr, reg_sr_wr, reg_sr_clr, reg_incr;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(.cpuoff(cpuoff), .gie(gie), .oscoff(oscoff), .pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr), .reg_dest(reg_dest), .reg_src(reg_src), .scg1(scg1),
    .status(status), .alu_stat(alu_stat), .alu_stat_wr(alu_stat_wr), .inst_bw(inst_bw),
    .inst_dest(inst_dest), .inst_src(inst_src), .mclk(mclk), .pc(pc), .puc(puc),
    .reg_dest_val(reg_dest_val), .reg_dest_wr(reg_dest_wr), .reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val), .reg_sp_wr(reg_sp_wr), .reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr), .reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  reg [15:0] exp [0:15];
  integer i;
  reg [15:0] v;

  task idle;
    begin
      alu_stat = 0; alu_stat_wr = 0; inst_bw = 0; inst_dest = 0; inst_src = 0;
      reg_dest_val = 0; reg_dest_wr = 0; reg_pc_call = 0; reg_sp_val = 0;
      reg_sp_wr = 0; reg_sr_wr = 0; reg_sr_clr = 0; reg_incr = 0;
    end
  endtask

  task wr(input integer n, input [15:0] val);
    begin
      @(negedge mclk);
      inst_dest = 16'h1 << n;
      reg_dest_val = val;
      reg_dest_wr = 1;
      if (n == 2) reg_sr_wr = 1;
      @(negedge mclk);
      reg_dest_wr = 0; reg_sr_wr = 0; inst_dest = 0;
    end
  endtask

  // Read at a negedge, check shortly after
  task rd(input integer n, input [15:0] e);
    begin
      @(negedge mclk);
      inst_src = 16'h1 << n;
      #1;
      if (reg_src !== e)
        $fatal(1, "FAIL: [REQ_SOURCE_READ] r%0d read %h expected %h", n, reg_src, e);
    end
  endtask

  // Read with sr_clr asserted; deasserted within the same phase
  task rd_clr(input integer n, input [15:0] e);
    begin
      @(negedge mclk);
      inst_src = 16'h1 << n;
      reg_sr_clr = 1;
      #1;
      if (reg_src !== e)
        $fatal(1, "FAIL: [REQ_SOURCE_READ] sr_clr with src r%0d gave %h expected %h", n, reg_src, e);
      reg_sr_clr = 0;
    end
  endtask

  initial begin
    idle; pc = 16'h0000; puc = 1;
    repeat (3) @(negedge mclk);
    puc = 0;
    @(negedge mclk);

    // read_r0: follows pc
    for (i = 0; i < 4; i = i + 1) begin
      case (i)
        0: pc = 16'h1234;
        1: pc = 16'hFFFE;
        2: pc = 16'h0000;
        default: pc = 16'hA5A6;
      endcase
      rd(0, pc);
    end

    // write and read r1, r3..r15
    for (i = 1; i < 16; i = i + 1) begin
      if (i != 2) begin
        exp[i] = 16'h1111 * i + 16'h0100 + i;
        if (i == 1) exp[i] = exp[i] & 16'hFFFE;
        wr(i, exp[i]);
        rd(i, exp[i]);
      end
    end

    // re-read all for aliasing
    pc = 16'h4321;
    for (i = 1; i < 16; i = i + 1)
      if (i != 2) rd(i, exp[i]);
    rd(0, 16'h4321);

    // read_r2: write SR, read back
    wr(2, 16'h0008);
    rd(2, 16'h0008);
    wr(2, 16'h0108);
    rd(2, 16'h0108);
    wr(2, 16'h0008);
    rd(2, 16'h0008);

    // read_with_sr_clr: forces r2 regardless of inst_src
    // Each check is within one phase; SR rewritten before each
    for (i = 0; i < 16; i = i + 1) begin
      wr(2, 16'h0008);
      rd_clr(i, 16'h0008);
      // sr_clr released before posedge; r2 unchanged
      @(negedge mclk);
      idle;
    end

    // Non-r2 regs still read normally after clr phases
    for (i = 3; i < 16; i = i + 1) rd(i, exp[i]);

    // sr_clr with inst_src zero still selects r2
    wr(2, 16'h0008);
    @(negedge mclk);
    inst_src = 16'h0000;
    reg_sr_clr = 1;
    #1;
    if (reg_src !== 16'h0008)
      $fatal(1, "FAIL: [REQ_SOURCE_READ] sr_clr with src none gave %h expected 0008", reg_src);
    reg_sr_clr = 0;
    @(negedge mclk);
    idle;

    $display("PASS: [REQ_SOURCE_READ]");
    $finish;
  end
endmodule
