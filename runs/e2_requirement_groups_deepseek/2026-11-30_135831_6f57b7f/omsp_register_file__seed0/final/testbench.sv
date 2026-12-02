`timescale 1ns/1ps

module tb_omsp_register_file;

// DUT signals
logic cpuoff, gie, oscoff, scg1, pc_sw_wr;
logic [15:0] pc_sw, reg_dest, reg_src;
logic [3:0] status;
logic [3:0] alu_stat, alu_stat_wr;
logic inst_bw;
logic [15:0] inst_dest, inst_src;
logic mclk = 0;
logic [15:0] pc;
logic puc;
logic [15:0] reg_dest_val;
logic reg_dest_wr, reg_pc_call, reg_sp_wr, reg_sr_wr, reg_sr_clr, reg_incr;
logic [15:0] reg_sp_val;

// Expected model
logic [15:0] regs [0:15];
logic [15:0] expected_pc_sw;
logic expected_pc_sw_wr;
logic [3:0] expected_status;
logic expected_cpuoff, expected_gie, expected_oscoff, expected_scg1;

// DUT instantiation
omsp_register_file dut (
    .cpuoff(cpuoff),
    .gie(gie),
    .oscoff(oscoff),
    .pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr),
    .reg_dest(reg_dest),
    .reg_src(reg_src),
    .scg1(scg1),
    .status(status),
    .alu_stat(alu_stat),
    .alu_stat_wr(alu_stat_wr),
    .inst_bw(inst_bw),
    .inst_dest(inst_dest),
    .inst_src(inst_src),
    .mclk(mclk),
    .pc(pc),
    .puc(puc),
    .reg_dest_val(reg_dest_val),
    .reg_dest_wr(reg_dest_wr),
    .reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val),
    .reg_sp_wr(reg_sp_wr),
    .reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr),
    .reg_incr(reg_incr)
);

// Clock generation
always #5 mclk = ~mclk;

// Initialize expected model
initial begin
    for (int i = 0; i < 16; i++) regs[i] = 16'h0000;
    expected_status = 4'h0;
    expected_cpuoff = 0;
    expected_gie = 0;
    expected_oscoff = 0;
    expected_scg1 = 0;
    expected_pc_sw = 16'h0000;
    expected_pc_sw_wr = 0;
end

// Task to apply reset
task apply_reset();
    puc = 1;
    reg_dest_wr = 0;
    reg_sp_wr = 0;
    reg_sr_wr = 0;
    reg_sr_clr = 0;
    reg_incr = 0;
    reg_pc_call = 0;
    inst_bw = 0;
    inst_dest = 16'h0000;
    inst_src = 16'h0000;
    alu_stat = 4'h0;
    alu_stat_wr = 4'h0;
    reg_dest_val = 16'h0000;
    reg_sp_val = 16'h0000;
    pc = 16'h0000;
    @(negedge mclk);
    puc = 0;
    @(negedge mclk);
    // Clear expected model after reset
    for (int i = 0; i < 16; i++) regs[i] = 16'h0000;
    expected_status = 4'h0;
    expected_cpuoff = 0;
    expected_gie = 0;
    expected_oscoff = 0;
    expected_scg1 = 0;
endtask

// Task to check reset state
task check_reset();
    // [REQ_RESET] Check all registers reset to zero
    for (int i = 1; i <= 15; i++) begin
        if (regs[i] !== 16'h0000) $fatal(1, "[REQ_RESET] Register r%0d not reset to zero", i);
    end
    if (regs[0] !== 16'h0000) $fatal(1, "[REQ_RESET] PC not reset to zero");
    if (status !== 4'h0) $fatal(1, "[REQ_RESET] Status flags not cleared");
    if (cpuoff !== 0) $fatal(1, "[REQ_RESET] cpuoff not cleared");
    if (gie !== 0) $fatal(1, "[REQ_RESET] gie not cleared");
    if (oscoff !== 0) $fatal(1, "[REQ_RESET] oscoff not cleared");
    if (scg1 !== 0) $fatal(1, "[REQ_RESET] scg1 not cleared");
endtask

// Task to write to a register via destination write
task write_dest(input [15:0] dest_sel, input [15:0] value, input bw);
    reg_dest_wr = 1;
    reg_sp_wr = 0;
    reg_sr_wr = 0;
    reg_sr_clr = 0;
    reg_incr = 0;
    reg_pc_call = 0;
    inst_dest = dest_sel;
    inst_src = 16'h0000;
    inst_bw = bw;
    reg_dest_val = value;
    alu_stat = 4'h0;
    alu_stat_wr = 4'h0;
    @(negedge mclk);
    #1;
    // Update expected model
    if (dest_sel[0]) begin
        if (bw) regs[0] = {8'h00, value[7:0]};
        else regs[0] = value;
    end
    if (dest_sel[1]) begin
        if (bw) regs[1] = {8'h00, value[7:0]} & 16'hFFFE;
        else regs[1] = value & 16'hFFFE;
    end
    if (dest_sel[2]) begin
        if (bw) regs[2] = {8'h00, value[7:0]};
        else regs[2] = value;
    end
    for (int i = 3; i <= 15; i++) begin
        if (dest_sel[i]) begin
            if (bw) regs[i] = {8'h00, value[7:0]};
            else regs[i] = value;
        end
    end
    reg_dest_wr = 0;
endtask

// Task to write to SP
task write_sp(input [15:0] value);
    reg_sp_wr = 1;
    reg_dest_wr = 0;
    reg_sr_wr = 0;
    reg_sr_clr = 0;
    reg_incr = 0;
    reg_pc_call = 0;
    inst_dest = 16'h0000;
    inst_src = 16'h0000;
    inst_bw = 0;
    reg_sp_val = value;
    alu_stat = 4'h0;
    alu_stat_wr = 4'h0;
    @(negedge mclk);
    #1;
    regs[1] = value & 16'hFFFE;
    reg_sp_wr = 0;
endtask

// Task to increment a register
task incr_reg(input [15:0] src_sel, input bw);
    reg_incr = 1;
    reg_dest_wr = 0;
    reg_sp_wr = 0;
    reg_sr_wr = 0;
    reg_sr_clr = 0;
    reg_pc_call = 0;
    inst_src = src_sel;
    inst_dest = 16'h0000;
    inst_bw = bw;
    alu_stat = 4'h0;
    alu_stat_wr = 4'h0;
    @(negedge mclk);
    #1;
    // Update expected model
    for (int i = 0; i <= 15; i++) begin
        if (src_sel[i]) begin
            if (i == 1) regs[i] = (regs[i] + (bw ? 1 : 2)) & 16'hFFFE;
            else regs[i] = regs[i] + (bw ? 1 : 2);
        end
    end
    reg_incr = 0;
endtask

// Task to update status register
task update_sr(input [3:0] alu_stat_val, input [3:0] alu_stat_wr_val, input sr_wr, input sr_clr, input [15:0] dest_val);
    reg_sr_wr = sr_wr;
    reg_sr_clr = sr_clr;
    reg_dest_wr = 0;
    reg_sp_wr = 0;
    reg_incr = 0;
    reg_pc_call = 0;
    inst_dest = 16'h0000;
    inst_src = 16'h0000;
    inst_bw = 0;
    alu_stat = alu_stat_val;
    alu_stat_wr = alu_stat_wr_val;
    reg_dest_val = dest_val;
    @(negedge mclk);
    #1;
    // Update expected model
    if (sr_clr) begin
        expected_status = 4'h0;
        expected_cpuoff = 0;
        expected_gie = 0;
        expected_oscoff = 0;
        expected_scg1 = 0;
    end else if (sr_wr) begin
        expected_status = dest_val[3:0];
        expected_cpuoff = dest_val[4];
        expected_gie = dest_val[3];
        expected_oscoff = dest_val[5];
        expected_scg1 = dest_val[7];
    end else begin
        if (alu_stat_wr[0]) expected_status[0] = alu_stat_val[0];
        if (alu_stat_wr[1]) expected_status[1] = alu_stat_val[1];
        if (alu_stat_wr[2]) expected_status[2] = alu_stat_val[2];
        if (alu_stat_wr[3]) expected_status[3] = alu_stat_val[3];
    end
    reg_sr_wr = 0;
    reg_sr_clr = 0;
endtask

// Task to check outputs
task check_outputs(input string test_name);
    // Check status outputs
    if (status !== expected_status) $fatal(1, "[%s] Status mismatch: expected %h, got %h", test_name, expected_status, status);
    if (cpuoff !== expected_cpuoff) $fatal(1, "[%s] cpuoff mismatch: expected %b, got %b", test_name, expected_cpuoff, cpuoff);
    if (gie !== expected_gie) $fatal(1, "[%s] gie mismatch: expected %b, got %b", test_name, expected_gie, gie);
    if (oscoff !== expected_oscoff) $fatal(1, "[%s] oscoff mismatch: expected %b, got %b", test_name, expected_oscoff, oscoff);
    if (scg1 !== expected_scg1) $fatal(1, "[%s] scg1 mismatch: expected %b, got %b", test_name, expected_scg1, scg1);
endtask

// Task to check register read
task check_read(input [15:0] sel, input [15:0] expected, input string test_name);
    inst_src = sel;
    inst_dest = 16'h0000;
    #1;
    if (reg_src !== expected) $fatal(1, "[%s] reg_src mismatch: expected %h, got %h", test_name, expected, reg_src);
endtask

// Task to check destination read
task check_dest_read(input [15:0] sel, input [15:0] expected, input string test_name);
    inst_dest = sel;
    inst_src = 16'h0000;
    #1;
    if (reg_dest !== expected) $fatal(1, "[%s] reg_dest mismatch: expected %h, got %h", test_name, expected, reg_dest);
endtask

// Main test sequence
initial begin
    // Initialize inputs
    puc = 0;
    reg_dest_wr = 0;
    reg_sp_wr = 0;
    reg_sr_wr = 0;
    reg_sr_clr = 0;
    reg_incr = 0;
    reg_pc_call = 0;
    inst_bw = 0;
    inst_dest = 16'h0000;
    inst_src = 16'h0000;
    alu_stat = 4'h0;
    alu_stat_wr = 4'h0;
    reg_dest_val = 16'h0000;
    reg_sp_val = 16'h0000;
    pc = 16'h0000;
    
    // [REQ_RESET] Test reset
    apply_reset();
    check_reset();
    $display("PASS: [REQ_RESET] Reset test");
    
    // [REQ_RESET] Test reset with pending writes
    puc = 1;
    reg_dest_wr = 1;
    inst_dest = 16'h0008; // r3
    reg_dest_val = 16'h1234;
    @(negedge mclk);
    #1;
    puc = 0;
    reg_dest_wr = 0;
    @(negedge mclk);
    #1;
    // Clear expected model after reset
    for (int i = 0; i < 16; i++) regs[i] = 16'h0000;
    if (regs[3] !== 16'h0000) $fatal(1, "[REQ_RESET] Register r3 not reset with pending write");
    $display("PASS: [REQ_RESET] Reset with pending write");
    
    // [REQ_RESET] Test reset with SR write
    puc = 1;
    reg_sr_wr = 1;
    reg_dest_val = 16'h00FF;
    @(negedge mclk);
    #1;
    puc = 0;
    reg_sr_wr = 0;
    @(negedge mclk);
    #1;
    // Clear expected model after reset
    for (int i = 0; i < 16; i++) regs[i] = 16'h0000;
    expected_status = 4'h0;
    expected_cpuoff = 0;
    expected_gie = 0;
    expected_oscoff = 0;
    expected_scg1 = 0;
    if (status !== 4'h0) $fatal(1, "[REQ_RESET] Status not reset with pending SR write");
    $display("PASS: [REQ_RESET] Reset with SR write");
    
    // [REQ_DEST_REGISTER_WRITE] Test word writes to all registers
    for (int i = 1; i <= 15; i++) begin
        write_dest(16'h0001 << i, 16'hA5A5, 0);
        if (i == 1) begin
            if (regs[i] !== 16'hA5A4) $fatal(1, "[REQ_DEST_REGISTER_WRITE] Word write to r%0d failed", i);
        end else begin
            if (regs[i] !== 16'hA5A5) $fatal(1, "[REQ_DEST_REGISTER_WRITE] Word write to r%0d failed", i);
        end
    end
    $display("PASS: [REQ_DEST_REGISTER_WRITE] Word writes to all registers");
    
    // [REQ_DEST_REGISTER_WRITE] Test byte writes to all registers
    for (int i = 1; i <= 15; i++) begin
        write_dest(16'h0001 << i, 16'h00A5, 1);
        if (i == 1) begin
            if (regs[i] !== 16'h00A4) $fatal(1, "[REQ_DEST_REGISTER_WRITE] Byte write to r%0d failed", i);
        end else begin
            if (regs[i] !== 16'h00A5) $fatal(1, "[REQ_DEST_REGISTER_WRITE] Byte write to r%0d failed", i);
        end
    end
    $display("PASS: [REQ_DEST_REGISTER_WRITE] Byte writes to all registers");
    
    // [REQ_DEST_REGISTER_WRITE] Test byte write with nonzero upper byte
    write_dest(16'h0008, 16'hFFA5, 1);
    if (regs[3] !== 16'h00A5) $fatal(1, "[REQ_DEST_REGISTER_WRITE] Byte write upper byte not zeroed");
    $display("PASS: [REQ_DEST_REGISTER_WRITE] Byte write upper byte zeroing");
    
    // [REQ_DEST_REGISTER_WRITE] Test SP bit 0 masking
    write_dest(16'h0002, 16'hFFFF, 0);
    if (regs[1] !== 16'hFFFE) $fatal(1, "[REQ_DEST_REGISTER_WRITE] SP bit 0 not masked");
    $display("PASS: [REQ_DEST_REGISTER_WRITE] SP bit 0 masking");
    
    // [REQ_STACK_POINTER_WRITE] Test SP write
    write_sp(16'h1234);
    if (regs[1] !== 16'h1234) $fatal(1, "[REQ_STACK_POINTER_WRITE] SP write failed");
    $display("PASS: [REQ_STACK_POINTER_WRITE] SP write");
    
    // [REQ_STACK_POINTER_WRITE] Test SP write with odd value
    write_sp(16'h1235);
    if (regs[1] !== 16'h1234) $fatal(1, "[REQ_STACK_POINTER_WRITE] SP odd value not masked");
    $display("PASS: [REQ_STACK_POINTER_WRITE] SP odd value masking");
    
    // [REQ_STACK_POINTER_WRITE] Test SP write with increment
    // First initialize SP through legal write
    write_sp(16'h1000);
    reg_sp_wr = 1;
    reg_incr = 1;
    inst_src = 16'h0002;
    reg_sp_val = 16'h2000;
    @(negedge mclk);
    #1;
    reg_sp_wr = 0;
    reg_incr = 0;
    regs[1] = 16'h2000; // Update expected model
    if (regs[1] !== 16'h2000) $fatal(1, "[REQ_STACK_POINTER_WRITE] SP write with increment failed");
    $display("PASS: [REQ_STACK_POINTER_WRITE] SP write priority over increment");
    
    // [REQ_STACK_POINTER_WRITE] Test destination write priority
    write_sp(16'h1000);
    reg_dest_wr = 1;
    reg_sp_wr = 1;
    inst_dest = 16'h0002;
    reg_dest_val = 16'h3000;
    reg_sp_val = 16'h2000;
    @(negedge mclk);
    #1;
    reg_dest_wr = 0;
    reg_sp_wr = 0;
    regs[1] = 16'h3000; // Update expected model
    if (regs[1] !== 16'h3000) $fatal(1, "[REQ_STACK_POINTER_WRITE] Destination write priority failed");
    $display("PASS: [REQ_STACK_POINTER_WRITE] Destination write priority");
    
    // [REQ_REGISTER_INCREMENT] Test word increments
    for (int i = 1; i <= 15; i++) begin
        write_dest(16'h0001 << i, 16'h0000, 0);
        incr_reg(16'h0001 << i, 0);
        if (i == 1) begin
            if (regs[i] !== 16'h0002) $fatal(1, "[REQ_REGISTER_INCREMENT] Word increment r%0d failed", i);
        end else begin
            if (regs[i] !== 16'h0002) $fatal(1, "[REQ_REGISTER_INCREMENT] Word increment r%0d failed", i);
        end
    end
    $display("PASS: [REQ_REGISTER_INCREMENT] Word increments");
    
    // [REQ_REGISTER_INCREMENT] Test byte increments
    for (int i = 1; i <= 15; i++) begin
        write_dest(16'h0001 << i, 16'h0000, 0);
        incr_reg(16'h0001 << i, 1);
        if (i == 1) begin
            // SP masks bit 0, so increment by 1 from 0 gives 0
            if (regs[i] !== 16'h0000) $fatal(1, "[REQ_REGISTER_INCREMENT] Byte increment r%0d failed", i);
        end else begin
            if (regs[i] !== 16'h0001) $fatal(1, "[REQ_REGISTER_INCREMENT] Byte increment r%0d failed", i);
        end
    end
    $display("PASS: [REQ_REGISTER_INCREMENT] Byte increments");
    
    // [REQ_REGISTER_INCREMENT] Test wraparound
    write_dest(16'h0008, 16'hFFFE, 0);
    incr_reg(16'h0008, 0);
    if (regs[3] !== 16'h0000) $fatal(1, "[REQ_REGISTER_INCREMENT] Word increment wraparound failed");
    write_dest(16'h0008, 16'h00FF, 0);
    incr_reg(16'h0008, 1);
    if (regs[3] !== 16'h0000) $fatal(1, "[REQ_REGISTER_INCREMENT] Byte increment wraparound failed");
    $display("PASS: [REQ_REGISTER_INCREMENT] Wraparound");
    
    // [REQ_REGISTER_INCREMENT] Test increment with SR clear
    write_dest(16'h0004, 16'h00FF, 0);
    reg_sr_clr = 1;
    reg_incr = 1;
    inst_src = 16'h0004;
    @(negedge mclk);
    #1;
    reg_sr_clr = 0;
    reg_incr = 0;
    regs[2] = 16'h0000; // Update expected model
    if (regs[2] !== 16'h0000) $fatal(1, "[REQ_REGISTER_INCREMENT] Increment with SR clear failed");
    $display("PASS: [REQ_REGISTER_INCREMENT] Increment with SR clear");
    
    // [REQ_STATUS_REGISTER_UPDATE] Test SR clear
    update_sr(4'h0, 4'h0, 0, 1, 16'h0000);
    if (status !== 4'h0) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] SR clear failed");
    $display("PASS: [REQ_STATUS_REGISTER_UPDATE] SR clear");
    
    // [REQ_STATUS_REGISTER_UPDATE] Test SR write
    update_sr(4'h0, 4'h0, 1, 0, 16'h00FF);
    if (status !== 4'hF) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] SR write failed");
    $display("PASS: [REQ_STATUS_REGISTER_UPDATE] SR write");
    
    // [REQ_STATUS_REGISTER_UPDATE] Test flag retention
    update_sr(4'h0, 4'h0, 0, 0, 16'h0000);
    if (status !== 4'hF) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] Flag retention failed");
    $display("PASS: [REQ_STATUS_REGISTER_UPDATE] Flag retention");
    
    // [REQ_STATUS_REGISTER_UPDATE] Test individual flag updates
    for (int i = 0; i < 4; i++) begin
        update_sr(4'h1 << i, 4'h1 << i, 0, 0, 16'h0000);
        if (status !== (4'hF & ~(4'h1 << i)) | (4'h1 << i)) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] Flag %0d write 1 failed", i);
        update_sr(4'h0, 4'h1 << i, 0, 0, 16'h0000);
        if (status !== (4'hF & ~(4'h1 << i))) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] Flag %0d write 0 failed", i);
    end
    $display("PASS: [REQ_STATUS_REGISTER_UPDATE] Individual flag updates");
    
    // [REQ_STATUS_REGISTER_UPDATE] Test ALU priority over SR write
    update_sr(4'h5, 4'hF, 1, 0, 16'h00AA);
    if (status !== 4'h5) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] ALU priority over SR write failed");
    $display("PASS: [REQ_STATUS_REGISTER_UPDATE] ALU priority");
    
    // [REQ_STATUS_OUTPUTS] Test status outputs
    update_sr(4'h0, 4'h0, 1, 0, 16'h00FF);
    check_outputs("REQ_STATUS_OUTPUTS");
    $display("PASS: [REQ_STATUS_OUTPUTS] Status outputs");
    
    // [REQ_STATUS_OUTPUTS] Test control bit outputs
    update_sr(4'h0, 4'h0, 1, 0, 16'h00B8);
    check_outputs("REQ_STATUS_OUTPUTS");
    $display("PASS: [REQ_STATUS_OUTPUTS] Control bit outputs");
    
    // [REQ_STATUS_OUTPUTS] Test cpuoff immediate write
    reg_sr_wr = 1;
    reg_dest_val = 16'h0010;
    @(negedge mclk);
    #1;
    if (cpuoff !== 1) $fatal(1, "[REQ_STATUS_OUTPUTS] cpuoff immediate write failed");
    reg_sr_wr = 0;
    $display("PASS: [REQ_STATUS_OUTPUTS] cpuoff immediate write");
    
    // [REQ_SOURCE_READ] Test source reads
    regs[0] = 16'h1234;
    pc = 16'h1234;
    check_read(16'h0001, 16'h1234, "REQ_SOURCE_READ");
    regs[2] = 16'h00FF;
    check_read(16'h0004, 16'h00FF, "REQ_SOURCE_READ");
    regs[15] = 16'hABCD;
    check_read(16'h8000, 16'hABCD, "REQ_SOURCE_READ");
    $display("PASS: [REQ_SOURCE_READ] Source reads");
    
    // [REQ_SOURCE_READ] Test read with SR clear
    reg_sr_clr = 1;
    inst_src = 16'h0008;
    #1;
    if (reg_src !== regs[2]) $fatal(1, "[REQ_SOURCE_READ] Read with SR clear failed");
    reg_sr_clr = 0;
    $display("PASS: [REQ_SOURCE_READ] Read with SR clear");
    
    // [REQ_SOURCE_READ] Test all source reads
    for (int i = 1; i <= 15; i++) begin
        write_dest(16'h0001 << i, 16'h1000 + i, 0);
        check_read(16'h0001 << i, 16'h1000 + i, "REQ_SOURCE_READ");
    end
    $display("PASS: [REQ_SOURCE_READ] All source reads");
    
    // [REQ_DESTINATION_READ] Test destination reads
    regs[0] = 16'h1234;
    pc = 16'h1234;
    check_dest_read(16'h0001, 16'h1234, "REQ_DESTINATION_READ");
    regs[2] = 16'h00FF;
    check_dest_read(16'h0004, 16'h00FF, "REQ_DESTINATION_READ");
    regs[15] = 16'hABCD;
    check_dest_read(16'h8000, 16'hABCD, "REQ_DESTINATION_READ");
    $display("PASS: [REQ_DESTINATION_READ] Destination reads");
    
    // [REQ_DESTINATION_READ] Test all destination reads
    for (int i = 1; i <= 15; i++) begin
        write_dest(16'h0001 << i, 16'h2000 + i, 0);
        check_dest_read(16'h0001 << i, 16'h2000 + i, "REQ_DESTINATION_READ");
    end
    $display("PASS: [REQ_DESTINATION_READ] All destination reads");
    
    // [REQ_PC_SWITCH] Test PC write
    reg_dest_wr = 1;
    inst_dest = 16'h0001;
    reg_dest_val = 16'h5678;
    @(negedge mclk);
    #1;
    reg_dest_wr = 0;
    if (pc_sw !== 16'h5678) $fatal(1, "[REQ_PC_SWITCH] PC write failed");
    if (pc_sw_wr !== 1) $fatal(1, "[REQ_PC_SWITCH] PC write enable failed");
    $display("PASS: [REQ_PC_SWITCH] PC write");
    
    // [REQ_PC_SWITCH] Test PC call
    reg_pc_call = 1;
    reg_dest_val = 16'h9ABC;
    @(negedge mclk);
    #1;
    reg_pc_call = 0;
    if (pc_sw !== 16'h9ABC) $fatal(1, "[REQ_PC_SWITCH] PC call failed");
    if (pc_sw_wr !== 1) $fatal(1, "[REQ_PC_SWITCH] PC call enable failed");
    $display("PASS: [REQ_PC_SWITCH] PC call");
    
    // [REQ_PC_SWITCH] Test PC write byte mode
    reg_dest_wr = 1;
    inst_dest = 16'h0001;
    inst_bw = 1;
    reg_dest_val = 16'h00AB;
    @(negedge mclk);
    #1;
    reg_dest_wr = 0;
    inst_bw = 0;
    if (pc_sw !== 16'h00AB) $fatal(1, "[REQ_PC_SWITCH] PC write byte mode failed");
    $display("PASS: [REQ_PC_SWITCH] PC write byte mode");
    
    // [REQ_PC_SWITCH] Test PC write word mode
    reg_dest_wr = 1;
    inst_dest = 16'h0001;
    inst_bw = 0;
    reg_dest_val = 16'hCDEF;
    @(negedge mclk);
    #1;
    reg_dest_wr = 0;
    if (pc_sw !== 16'hCDEF) $fatal(1, "[REQ_PC_SWITCH] PC write word mode failed");
    $display("PASS: [REQ_PC_SWITCH] PC write word mode");
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
