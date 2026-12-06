module tb_REQ_STACK_POINTER_WRITE;
  reg mclk = 0;
  reg puc = 1;
  reg [3:0] alu_stat = 0, alu_stat_wr = 0;
  reg inst_bw = 0;
  reg [15:0] inst_dest = 0, inst_src = 16'h0002, pc = 0, reg_dest_val = 0, reg_sp_val = 0;
  reg reg_dest_wr = 0, reg_pc_call = 0, reg_sp_wr = 0, reg_sr_wr = 0, reg_sr_clr = 0, reg_incr = 0;
  wire cpuoff, gie, oscoff, pc_sw_wr, scg1;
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

  task idle;
    begin
      reg_dest_wr = 0; reg_sp_wr = 0; reg_incr = 0; inst_dest = 0; inst_src = 16'h0002;
    end
  endtask

  // Stimulus is applied at negedge; exactly one posedge is consumed here.
  task step;
    begin
      @(posedge mclk);
      #1;
    end
  endtask

  task chk(input [15:0] exp, input [255:0] what);
    begin
      idle;
      #1;
      if (reg_src !== exp) begin
        $display("%0s: got %h exp %h", what, reg_src, exp);
        $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] r1 mismatch");
      end
    end
  endtask

  integer i;
  reg [15:0] v;

  initial begin
    @(negedge mclk);
    @(negedge mclk);
    puc = 0;
    // sp write active
    @(negedge mclk);
    reg_sp_val = 16'h1234; reg_sp_wr = 1;
    step; chk(16'h1234, "sp_write");
    // odd value
    @(negedge mclk);
    reg_sp_val = 16'h5679; reg_sp_wr = 1;
    step; chk(16'h5678, "sp_odd");
    // no write without enable
    @(negedge mclk);
    idle; reg_sp_val = 16'hAAAA;
    step; chk(16'h5678, "no_wr");
    // several odd/even values
    for (i = 0; i < 8; i = i + 1) begin
      v = 16'h0101 * (i + 1) + 16'h0F03 * i + 1;
      @(negedge mclk);
      reg_sp_val = v; reg_sp_wr = 1;
      step; chk(v & 16'hFFFE, "sp_loop");
    end
    // sp write with increment: sp write wins
    for (i = 0; i < 2; i = i + 1) begin
      @(negedge mclk);
      inst_bw = i; reg_sp_val = 16'h2001; reg_sp_wr = 1;
      inst_src = 16'h0002; reg_incr = 1;
      step; chk(16'h2000, "sp_with_incr");
    end
    // increment alone (word)
    @(negedge mclk);
    inst_bw = 0; reg_sp_wr = 0; inst_src = 16'h0002; reg_incr = 1;
    step; chk(16'h2002, "incr_alone");
    // destination write priority
    @(negedge mclk);
    inst_bw = 0; inst_dest = 16'h0002; reg_dest_wr = 1; reg_dest_val = 16'h4440;
    reg_sp_val = 16'h7770; reg_sp_wr = 1; reg_incr = 0; inst_src = 16'h0002;
    step; chk(16'h4440, "dest_priority");
    // dest priority with incr too
    @(negedge mclk);
    inst_dest = 16'h0002; reg_dest_wr = 1; reg_dest_val = 16'h3330;
    reg_sp_val = 16'h6660; reg_sp_wr = 1; reg_incr = 1; inst_src = 16'h0002;
    step; chk(16'h3330, "dest_priority_incr");
    // dest write to other register does not block sp write
    @(negedge mclk);
    inst_dest = 16'h0010; reg_dest_wr = 1; reg_dest_val = 16'h1110;
    reg_sp_val = 16'h8880; reg_sp_wr = 1; reg_incr = 0;
    step; chk(16'h8880, "other_dest");
    // reset priority
    @(negedge mclk);
    idle; reg_sp_val = 16'h9990; reg_sp_wr = 1; puc = 1;
    step; chk(16'h0000, "reset");
    puc = 0;
    $display("PASS: [REQ_STACK_POINTER_WRITE]");
    $finish;
  end
endmodule
