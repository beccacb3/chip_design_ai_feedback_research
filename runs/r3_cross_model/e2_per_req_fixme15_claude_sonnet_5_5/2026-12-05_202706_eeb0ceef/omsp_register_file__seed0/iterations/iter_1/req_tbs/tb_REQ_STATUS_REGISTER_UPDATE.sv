module tb_REQ_STATUS_REGISTER_UPDATE;
  reg mclk=0, puc=1;
  reg [3:0] alu_stat=0, alu_stat_wr=0;
  reg inst_bw=0;
  reg [15:0] inst_dest=0, inst_src=0, pc=16'h1000, reg_dest_val=0, reg_sp_val=0;
  reg reg_dest_wr=0, reg_pc_call=0, reg_sp_wr=0, reg_sr_wr=0, reg_sr_clr=0, reg_incr=0;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(.cpuoff(cpuoff),.gie(gie),.oscoff(oscoff),.pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr),.reg_dest(reg_dest),.reg_src(reg_src),.scg1(scg1),
    .status(status),.alu_stat(alu_stat),.alu_stat_wr(alu_stat_wr),.inst_bw(inst_bw),
    .inst_dest(inst_dest),.inst_src(inst_src),.mclk(mclk),.pc(pc),.puc(puc),
    .reg_dest_val(reg_dest_val),.reg_dest_wr(reg_dest_wr),.reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val),.reg_sp_wr(reg_sp_wr),.reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr),.reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  reg c, z, n, v;
  reg [7:3] hi;

  task check;
    begin
      if (status !== {v,n,z,c}) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] status %b exp %b", status, {v,n,z,c});
      if (gie !== hi[3]) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] gie");
      if (cpuoff !== hi[4]) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] cpuoff");
      if (oscoff !== hi[5]) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] oscoff");
      if (scg1 !== hi[7]) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] scg1");
    end
  endtask

  // one cycle: drive, clock, update model, check
  task cyc(input clr, input srw, input [15:0] val, input [3:0] as, input [3:0] aw);
    begin
      @(negedge mclk);
      reg_sr_clr = clr; reg_sr_wr = srw; reg_dest_val = val;
      alu_stat = as; alu_stat_wr = aw;
      @(negedge mclk);
      if (clr) begin c=0; z=0; n=0; v=0; hi=0; end
      else begin
        if (aw[0]) c = as[0]; else if (srw) c = val[0];
        if (aw[1]) z = as[1]; else if (srw) z = val[1];
        if (aw[2]) n = as[2]; else if (srw) n = val[2];
        if (aw[3]) v = as[3]; else if (srw) v = val[8];
        if (srw) hi = val[7:3];
      end
      check;
    end
  endtask

  integer i, k;
  reg [15:0] rv;
  reg rc, rs;
  reg [3:0] ra, rw;
  initial begin
    repeat (2) @(negedge mclk);
    puc = 0;
    c=0; z=0; n=0; v=0; hi=0;
    @(negedge mclk);
    check;
    // sr_clear_active: write ones then clear (clear alone, stale alu data present)
    cyc(0,1,16'hFFFF,0,0);
    cyc(1,0,16'h0000,4'hF,0);
    cyc(0,1,16'hFFFF,0,0);
    cyc(1,0,16'hFFFF,4'hF,0);
    // sr_write_update
    cyc(0,1,16'h0155,0,0);
    cyc(0,1,16'h00A8,0,0);
    cyc(0,1,16'h0007,0,0);
    cyc(0,1,16'h01FF,0,0);
    // retain
    cyc(0,0,16'hFFFF,4'hF,0);
    cyc(0,0,16'h0000,4'h0,0);
    // per-flag alu write 0/1, and alu priority over sr write
    for (i=0;i<4;i=i+1) begin
      cyc(0,0,0,4'hF,4'h0);
      cyc(0,0,0,4'h0,4'h1<<i);
      cyc(0,0,0,4'hF,4'h1<<i);
      cyc(0,0,0,4'h0,4'h1<<i);
      cyc(0,1,16'hFFFF,4'h0,4'h1<<i);
      cyc(0,1,16'h0000,4'hF,4'h1<<i);
    end
    // random mix; clear never overlaps with writes
    for (k=0;k<300;k=k+1) begin
      rv = $random;
      rc = (($random & 7)==0);
      rs = $random;
      ra = $random;
      rw = $random;
      if (rc) begin rs = 0; rw = 0; end
      cyc(rc, rs, rv, ra, rw);
    end
    $display("PASS: [REQ_STATUS_REGISTER_UPDATE]");
    $finish;
  end
endmodule
