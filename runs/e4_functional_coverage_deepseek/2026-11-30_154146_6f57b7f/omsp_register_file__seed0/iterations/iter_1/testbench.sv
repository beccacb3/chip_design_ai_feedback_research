module tb_omsp_register_file;

// DUT signals
logic        cpuoff;
logic        gie;
logic        oscoff;
logic [15:0] pc_sw;
logic        pc_sw_wr;
logic [15:0] reg_dest;
logic [15:0] reg_src;
logic        scg1;
logic  [3:0] status;
logic  [3:0] alu_stat;
logic  [3:0] alu_stat_wr;
logic        inst_bw;
logic [15:0] inst_dest;
logic [15:0] inst_src;
logic        mclk;
logic [15:0] pc;
logic        puc;
logic [15:0] reg_dest_val;
logic        reg_dest_wr;
logic        reg_pc_call;
logic [15:0] reg_sp_val;
logic        reg_sp_wr;
logic        reg_sr_wr;
logic        reg_sr_clr;
logic        reg_incr;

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
initial mclk = 0;
always #5 mclk = ~mclk;

// One-hot select values
localparam [15:0] SEL_R0  = 16'h0001;
localparam [15:0] SEL_R1  = 16'h0002;
localparam [15:0] SEL_R2  = 16'h0004;
localparam [15:0] SEL_R3  = 16'h0008;
localparam [15:0] SEL_R4  = 16'h0010;
localparam [15:0] SEL_R5  = 16'h0020;
localparam [15:0] SEL_R6  = 16'h0040;
localparam [15:0] SEL_R7  = 16'h0080;
localparam [15:0] SEL_R8  = 16'h0100;
localparam [15:0] SEL_R9  = 16'h0200;
localparam [15:0] SEL_R10 = 16'h0400;
localparam [15:0] SEL_R11 = 16'h0800;
localparam [15:0] SEL_R12 = 16'h1000;
localparam [15:0] SEL_R13 = 16'h2000;
localparam [15:0] SEL_R14 = 16'h4000;
localparam [15:0] SEL_R15 = 16'h8000;

// Task to apply reset
task apply_reset();
    puc = 1;
    inst_dest = 16'h0000;
    inst_src = 16'h0000;
    reg_dest_wr = 0;
    reg_sp_wr = 0;
    reg_sr_wr = 0;
    reg_sr_clr = 0;
    reg_incr = 0;
    reg_pc_call = 0;
    inst_bw = 0;
    alu_stat = 4'h0;
    alu_stat_wr = 4'h0;
    reg_dest_val = 16'h0000;
    reg_sp_val = 16'h0000;
    pc = 16'h0000;
    @(posedge mclk);
    #1;
    puc = 0;
    @(posedge mclk);
    #1;
endtask

// Task to write to a register
task write_register(input [15:0] dest_sel, input [15:0] value, input bw);
    @(negedge mclk);
    inst_dest = dest_sel;
    reg_dest_val = value;
    reg_dest_wr = 1;
    inst_bw = bw;
    @(posedge mclk);
    #1;
    inst_dest = 16'h0000;
    reg_dest_wr = 0;
    inst_bw = 0;
endtask

// Task to write to stack pointer
task write_sp(input [15:0] value);
    @(negedge mclk);
    reg_sp_val = value;
    reg_sp_wr = 1;
    @(posedge mclk);
    #1;
    reg_sp_wr = 0;
endtask

// Task to increment register
task increment_register(input [15:0] src_sel, input bw);
    @(negedge mclk);
    inst_src = src_sel;
    reg_incr = 1;
    inst_bw = bw;
    @(posedge mclk);
    #1;
    inst_src = 16'h0000;
    reg_incr = 0;
    inst_bw = 0;
endtask

// Task to write status register
task write_sr(input [15:0] value);
    @(negedge mclk);
    inst_dest = SEL_R2;
    reg_dest_val = value;
    reg_dest_wr = 1;
    reg_sr_wr = 1;
    @(posedge mclk);
    #1;
    inst_dest = 16'h0000;
    reg_dest_wr = 0;
    reg_sr_wr = 0;
endtask

// Task to check register value
task check_register(input [15:0] sel, input [15:0] expected, input string msg);
    logic [15:0] actual;
    @(negedge mclk);
    inst_dest = sel;
    inst_src = sel;
    #1;
    actual = reg_dest;
    if (actual !== expected) begin
        $fatal(1, "FAIL: %s - expected %04h, got %04h", msg, expected, actual);
    end
    inst_dest = 16'h0000;
    inst_src = 16'h0000;
endtask

// Task to check source read
task check_src_read(input [15:0] sel, input [15:0] expected, input string msg);
    @(negedge mclk);
    inst_src = sel;
    #1;
    if (reg_src !== expected) begin
        $fatal(1, "FAIL: %s - expected %04h, got %04h", msg, expected, reg_src);
    end
    inst_src = 16'h0000;
endtask

// Task to check dest read
task check_dest_read(input [15:0] sel, input [15:0] expected, input string msg);
    @(negedge mclk);
    inst_dest = sel;
    #1;
    if (reg_dest !== expected) begin
        $fatal(1, "FAIL: %s - expected %04h, got %04h", msg, expected, reg_dest);
    end
    inst_dest = 16'h0000;
endtask

// Task to check status outputs
task check_status_outputs(input [15:0] sr_value, input string msg);
    if (status[0] !== sr_value[0]) $fatal(1, "FAIL: %s - C flag mismatch", msg);
    if (status[1] !== sr_value[1]) $fatal(1, "FAIL: %s - Z flag mismatch", msg);
    if (status[2] !== sr_value[2]) $fatal(1, "FAIL: %s - N flag mismatch", msg);
    if (status[3] !== sr_value[3]) $fatal(1, "FAIL: %s - V flag mismatch", msg);
    if (gie !== sr_value[3]) $fatal(1, "FAIL: %s - GIE mismatch", msg);
    if (cpuoff !== sr_value[4]) $fatal(1, "FAIL: %s - CPUOFF mismatch", msg);
    if (oscoff !== sr_value[5]) $fatal(1, "FAIL: %s - OSCOFF mismatch", msg);
    if (scg1 !== sr_value[7]) $fatal(1, "FAIL: %s - SCG1 mismatch", msg);
endtask

// Main test sequence
initial begin
    // Initialize all signals
    puc = 0;
    inst_dest = 16'h0000;
    inst_src = 16'h0000;
    reg_dest_wr = 0;
    reg_sp_wr = 0;
    reg_sr_wr = 0;
    reg_sr_clr = 0;
    reg_incr = 0;
    reg_pc_call = 0;
    inst_bw = 0;
    alu_stat = 4'h0;
    alu_stat_wr = 4'h0;
    reg_dest_val = 16'h0000;
    reg_sp_val = 16'h0000;
    pc = 16'h0000;
    
    // [REQ_RESET] Test reset
    apply_reset();
    check_register(SEL_R2, 16'h0000, "[REQ_RESET] puc_asserted r2");
    check_register(SEL_R4, 16'h0000, "[REQ_RESET] puc_asserted r4");
    check_register(SEL_R8, 16'h0000, "[REQ_RESET] puc_asserted r8");
    check_register(SEL_R15, 16'h0000, "[REQ_RESET] puc_asserted r15");
    check_status_outputs(16'h0000, "[REQ_RESET] puc_asserted status");
    
    // [REQ_RESET] Test reset with pending writes
    @(negedge mclk);
    puc = 1;
    inst_dest = SEL_R4;
    reg_dest_val = 16'hAAAA;
    reg_dest_wr = 1;
    reg_sp_wr = 1;
    reg_sp_val = 16'hBBBB;
    reg_sr_wr = 1;
    @(posedge mclk);
    #1;
    puc = 0;
    reg_dest_wr = 0;
    reg_sp_wr = 0;
    reg_sr_wr = 0;
    inst_dest = 16'h0000;
    check_register(SEL_R4, 16'h0000, "[REQ_RESET] puc_with_dest_write");
    check_register(SEL_R2, 16'h0000, "[REQ_RESET] puc_with_sr_write");
    
    // [REQ_DEST_REGISTER_WRITE] Test word writes to various registers
    write_register(SEL_R1, 16'h1234, 0);
    check_register(SEL_R1, 16'h1234, "[REQ_DEST_REGISTER_WRITE] word_write_r1");
    
    write_register(SEL_R3, 16'h5678, 0);
    check_register(SEL_R3, 16'h5678, "[REQ_DEST_REGISTER_WRITE] word_write_r3");
    
    write_register(SEL_R4, 16'h9ABC, 0);
    check_register(SEL_R4, 16'h9ABC, "[REQ_DEST_REGISTER_WRITE] word_write_r4");
    
    write_register(SEL_R5, 16'hDEF0, 0);
    check_register(SEL_R5, 16'hDEF0, "[REQ_DEST_REGISTER_WRITE] word_write_r5");
    
    write_register(SEL_R6, 16'h1111, 0);
    check_register(SEL_R6, 16'h1111, "[REQ_DEST_REGISTER_WRITE] word_write_r6");
    
    write_register(SEL_R7, 16'h2222, 0);
    check_register(SEL_R7, 16'h2222, "[REQ_DEST_REGISTER_WRITE] word_write_r7");
    
    write_register(SEL_R8, 16'h3333, 0);
    check_register(SEL_R8, 16'h3333, "[REQ_DEST_REGISTER_WRITE] word_write_r8");
    
    write_register(SEL_R9, 16'h4444, 0);
    check_register(SEL_R9, 16'h4444, "[REQ_DEST_REGISTER_WRITE] word_write_r9");
    
    write_register(SEL_R10, 16'h5555, 0);
    check_register(SEL_R10, 16'h5555, "[REQ_DEST_REGISTER_WRITE] word_write_r10");
    
    write_register(SEL_R11, 16'h6666, 0);
    check_register(SEL_R11, 16'h6666, "[REQ_DEST_REGISTER_WRITE] word_write_r11");
    
    write_register(SEL_R12, 16'h7777, 0);
    check_register(SEL_R12, 16'h7777, "[REQ_DEST_REGISTER_WRITE] word_write_r12");
    
    write_register(SEL_R13, 16'h8888, 0);
    check_register(SEL_R13, 16'h8888, "[REQ_DEST_REGISTER_WRITE] word_write_r13");
    
    write_register(SEL_R14, 16'h9999, 0);
    check_register(SEL_R14, 16'h9999, "[REQ_DEST_REGISTER_WRITE] word_write_r14");
    
    write_register(SEL_R15, 16'hAAAA, 0);
    check_register(SEL_R15, 16'hAAAA, "[REQ_DEST_REGISTER_WRITE] word_write_r15");
    
    // [REQ_DEST_REGISTER_WRITE] Test byte writes
    // Note: R1 masks bit 0, so byte write of 0xAB becomes 0xAA
    write_register(SEL_R1, 16'h00AB, 1);
    check_register(SEL_R1, 16'h00AA, "[REQ_DEST_REGISTER_WRITE] byte_write_r1");
    
    write_register(SEL_R3, 16'h00CD, 1);
    check_register(SEL_R3, 16'h00CD, "[REQ_DEST_REGISTER_WRITE] byte_write_r3");
    
    write_register(SEL_R4, 16'h00EF, 1);
    check_register(SEL_R4, 16'h00EF, "[REQ_DEST_REGISTER_WRITE] byte_write_r4");
    
    write_register(SEL_R5, 16'h0011, 1);
    check_register(SEL_R5, 16'h0011, "[REQ_DEST_REGISTER_WRITE] byte_write_r5");
    
    write_register(SEL_R6, 16'h0022, 1);
    check_register(SEL_R6, 16'h0022, "[REQ_DEST_REGISTER_WRITE] byte_write_r6");
    
    write_register(SEL_R7, 16'h0033, 1);
    check_register(SEL_R7, 16'h0033, "[REQ_DEST_REGISTER_WRITE] byte_write_r7");
    
    write_register(SEL_R8, 16'h0044, 1);
    check_register(SEL_R8, 16'h0044, "[REQ_DEST_REGISTER_WRITE] byte_write_r8");
    
    write_register(SEL_R9, 16'h0055, 1);
    check_register(SEL_R9, 16'h0055, "[REQ_DEST_REGISTER_WRITE] byte_write_r9");
    
    write_register(SEL_R10, 16'h0066, 1);
    check_register(SEL_R10, 16'h0066, "[REQ_DEST_REGISTER_WRITE] byte_write_r10");
    
    write_register(SEL_R11, 16'h0077, 1);
    check_register(SEL_R11, 16'h0077, "[REQ_DEST_REGISTER_WRITE] byte_write_r11");
    
    write_register(SEL_R12, 16'h0088, 1);
    check_register(SEL_R12, 16'h0088, "[REQ_DEST_REGISTER_WRITE] byte_write_r12");
    
    write_register(SEL_R13, 16'h0099, 1);
    check_register(SEL_R13, 16'h0099, "[REQ_DEST_REGISTER_WRITE] byte_write_r13");
    
    write_register(SEL_R14, 16'h00AA, 1);
    check_register(SEL_R14, 16'h00AA, "[REQ_DEST_REGISTER_WRITE] byte_write_r14");
    
    write_register(SEL_R15, 16'h00BB, 1);
    check_register(SEL_R15, 16'h00BB, "[REQ_DEST_REGISTER_WRITE] byte_write_r15");
    
    // [REQ_DEST_REGISTER_WRITE] Test byte write with nonzero upper byte
    write_register(SEL_R3, 16'hFFAB, 1);
    check_register(SEL_R3, 16'h00AB, "[REQ_DEST_REGISTER_WRITE] byte_write_nonzero_upper_byte");
    
    // [REQ_DEST_REGISTER_WRITE] Test odd stack pointer destination
    write_register(SEL_R1, 16'h1235, 0);
    check_register(SEL_R1, 16'h1234, "[REQ_DEST_REGISTER_WRITE] odd_stack_pointer_destination");
    
    // [REQ_STACK_POINTER_WRITE] Test SP write
    write_sp(16'h3456);
    check_register(SEL_R1, 16'h3456, "[REQ_STACK_POINTER_WRITE] sp_write_active");
    
    write_sp(16'h3457);
    check_register(SEL_R1, 16'h3456, "[REQ_STACK_POINTER_WRITE] sp_write_odd_value");
    
    // [REQ_STACK_POINTER_WRITE] Test SP write with increment
    @(negedge mclk);
    reg_sp_val = 16'h4000;
    reg_sp_wr = 1;
    inst_src = SEL_R1;
    reg_incr = 1;
    @(posedge mclk);
    #1;
    reg_sp_wr = 0;
    reg_incr = 0;
    inst_src = 16'h0000;
    check_register(SEL_R1, 16'h4000, "[REQ_STACK_POINTER_WRITE] sp_write_with_increment");
    
    // [REQ_STACK_POINTER_WRITE] Test destination write priority over SP write
    @(negedge mclk);
    reg_sp_val = 16'h5000;
    reg_sp_wr = 1;
    inst_dest = SEL_R1;
    reg_dest_val = 16'h6000;
    reg_dest_wr = 1;
    @(posedge mclk);
    #1;
    reg_sp_wr = 0;
    reg_dest_wr = 0;
    inst_dest = 16'h0000;
    check_register(SEL_R1, 16'h6000, "[REQ_STACK_POINTER_WRITE] destination_write_priority");
    
    // [REQ_REGISTER_INCREMENT] Test word increments
    write_register(SEL_R1, 16'h0000, 0);
    increment_register(SEL_R1, 0);
    check_register(SEL_R1, 16'h0002, "[REQ_REGISTER_INCREMENT] word_increment_r1");
    
    write_register(SEL_R3, 16'h0000, 0);
    increment_register(SEL_R3, 0);
    check_register(SEL_R3, 16'h0002, "[REQ_REGISTER_INCREMENT] word_increment_r3");
    
    write_register(SEL_R4, 16'h0000, 0);
    increment_register(SEL_R4, 0);
    check_register(SEL_R4, 16'h0002, "[REQ_REGISTER_INCREMENT] word_increment_r4");
    
    write_register(SEL_R5, 16'h0000, 0);
    increment_register(SEL_R5, 0);
    check_register(SEL_R5, 16'h0002, "[REQ_REGISTER_INCREMENT] word_increment_r5");
    
    write_register(SEL_R6, 16'h0000, 0);
    increment_register(SEL_R6, 0);
    check_register(SEL_R6, 16'h0002, "[REQ_REGISTER_INCREMENT] word_increment_r6");
    
    write_register(SEL_R7, 16'h0000, 0);
    increment_register(SEL_R7, 0);
    check_register(SEL_R7, 16'h0002, "[REQ_REGISTER_INCREMENT] word_increment_r7");
    
    write_register(SEL_R8, 16'h0000, 0);
    increment_register(SEL_R8, 0);
    check_register(SEL_R8, 16'h0002, "[REQ_REGISTER_INCREMENT] word_increment_r8");
    
    write_register(SEL_R9, 16'h0000, 0);
    increment_register(SEL_R9, 0);
    check_register(SEL_R9, 16'h0002, "[REQ_REGISTER_INCREMENT] word_increment_r9");
    
    write_register(SEL_R10, 16'h0000, 0);
    increment_register(SEL_R10, 0);
    check_register(SEL_R10, 16'h0002, "[REQ_REGISTER_INCREMENT] word_increment_r10");
    
    write_register(SEL_R11, 16'h0000, 0);
    increment_register(SEL_R11, 0);
    check_register(SEL_R11, 16'h0002, "[REQ_REGISTER_INCREMENT] word_increment_r11");
    
    write_register(SEL_R12, 16'h0000, 0);
    increment_register(SEL_R12, 0);
    check_register(SEL_R12, 16'h0002, "[REQ_REGISTER_INCREMENT] word_increment_r12");
    
    write_register(SEL_R13, 16'h0000, 0);
    increment_register(SEL_R13, 0);
    check_register(SEL_R13, 16'h0002, "[REQ_REGISTER_INCREMENT] word_increment_r13");
    
    write_register(SEL_R14, 16'h0000, 0);
    increment_register(SEL_R14, 0);
    check_register(SEL_R14, 16'h0002, "[REQ_REGISTER_INCREMENT] word_increment_r14");
    
    write_register(SEL_R15, 16'h0000, 0);
    increment_register(SEL_R15, 0);
    check_register(SEL_R15, 16'h0002, "[REQ_REGISTER_INCREMENT] word_increment_r15");
    
    // [REQ_REGISTER_INCREMENT] Test byte increments
    // Note: R1 masks bit 0, so byte increment of 0x0000 becomes 0x0000
    write_register(SEL_R1, 16'h0000, 0);
    increment_register(SEL_R1, 1);
    check_register(SEL_R1, 16'h0000, "[REQ_REGISTER_INCREMENT] byte_increment_r1");
    
    write_register(SEL_R3, 16'h0000, 0);
    increment_register(SEL_R3, 1);
    check_register(SEL_R3, 16'h0001, "[REQ_REGISTER_INCREMENT] byte_increment_r3");
    
    write_register(SEL_R4, 16'h0000, 0);
    increment_register(SEL_R4, 1);
    check_register(SEL_R4, 16'h0001, "[REQ_REGISTER_INCREMENT] byte_increment_r4");
    
    write_register(SEL_R5, 16'h0000, 0);
    increment_register(SEL_R5, 1);
    check_register(SEL_R5, 16'h0001, "[REQ_REGISTER_INCREMENT] byte_increment_r5");
    
    write_register(SEL_R6, 16'h0000, 0);
    increment_register(SEL_R6, 1);
    check_register(SEL_R6, 16'h0001, "[REQ_REGISTER_INCREMENT] byte_increment_r6");
    
    write_register(SEL_R7, 16'h0000, 0);
    increment_register(SEL_R7, 1);
    check_register(SEL_R7, 16'h0001, "[REQ_REGISTER_INCREMENT] byte_increment_r7");
    
    write_register(SEL_R8, 16'h0000, 0);
    increment_register(SEL_R8, 1);
    check_register(SEL_R8, 16'h0001, "[REQ_REGISTER_INCREMENT] byte_increment_r8");
    
    write_register(SEL_R9, 16'h0000, 0);
    increment_register(SEL_R9, 1);
    check_register(SEL_R9, 16'h0001, "[REQ_REGISTER_INCREMENT] byte_increment_r9");
    
    write_register(SEL_R10, 16'h0000, 0);
    increment_register(SEL_R10, 1);
    check_register(SEL_R10, 16'h0001, "[REQ_REGISTER_INCREMENT] byte_increment_r10");
    
    write_register(SEL_R11, 16'h0000, 0);
    increment_register(SEL_R11, 1);
    check_register(SEL_R11, 16'h0001, "[REQ_REGISTER_INCREMENT] byte_increment_r11");
    
    write_register(SEL_R12, 16'h0000, 0);
    increment_register(SEL_R12, 1);
    check_register(SEL_R12, 16'h0001, "[REQ_REGISTER_INCREMENT] byte_increment_r12");
    
    write_register(SEL_R13, 16'h0000, 0);
    increment_register(SEL_R13, 1);
    check_register(SEL_R13, 16'h0001, "[REQ_REGISTER_INCREMENT] byte_increment_r13");
    
    write_register(SEL_R14, 16'h0000, 0);
    increment_register(SEL_R14, 1);
    check_register(SEL_R14, 16'h0001, "[REQ_REGISTER_INCREMENT] byte_increment_r14");
    
    write_register(SEL_R15, 16'h0000, 0);
    increment_register(SEL_R15, 1);
    check_register(SEL_R15, 16'h0001, "[REQ_REGISTER_INCREMENT] byte_increment_r15");
    
    // [REQ_REGISTER_INCREMENT] Test wraparound
    write_register(SEL_R3, 16'hFFFE, 0);
    increment_register(SEL_R3, 0);
    check_register(SEL_R3, 16'h0000, "[REQ_REGISTER_INCREMENT] word_increment_wraparound");
    
    // Byte increment wraps the full 16-bit value, not just the lower byte
    write_register(SEL_R3, 16'h00FF, 0);
    increment_register(SEL_R3, 1);
    check_register(SEL_R3, 16'h0100, "[REQ_REGISTER_INCREMENT] byte_increment_wraparound");
    
    // [REQ_REGISTER_INCREMENT] Test increment with SR clear
    write_register(SEL_R3, 16'h0000, 0);
    @(negedge mclk);
    inst_src = SEL_R3;
    reg_incr = 1;
    reg_sr_clr = 1;
    @(posedge mclk);
    #1;
    inst_src = 16'h0000;
    reg_incr = 0;
    reg_sr_clr = 0;
    check_register(SEL_R3, 16'h0002, "[REQ_REGISTER_INCREMENT] increment_with_sr_clr");
    
    // [REQ_STATUS_REGISTER_UPDATE] Test SR clear
    write_sr(16'h00FF);
    @(negedge mclk);
    reg_sr_clr = 1;
    @(posedge mclk);
    #1;
    reg_sr_clr = 0;
    check_register(SEL_R2, 16'h0000, "[REQ_STATUS_REGISTER_UPDATE] sr_clear_active");
    
    // [REQ_STATUS_REGISTER_UPDATE] Test SR write
    write_sr(16'h00AA);
    check_register(SEL_R2, 16'h00AA, "[REQ_STATUS_REGISTER_UPDATE] sr_write_update");
    
    // [REQ_STATUS_REGISTER_UPDATE] Test flag retention
    write_sr(16'h000F);
    @(negedge mclk);
    alu_stat = 4'h0;
    alu_stat_wr = 4'h0;
    @(posedge mclk);
    #1;
    check_register(SEL_R2, 16'h000F, "[REQ_STATUS_REGISTER_UPDATE] sr_retain_flags");
    
    // [REQ_STATUS_REGISTER_UPDATE] Test ALU flag updates
    write_sr(16'h0000);
    @(negedge mclk);
    alu_stat = 4'h1;
    alu_stat_wr = 4'h1;
    @(posedge mclk);
    #1;
    alu_stat_wr = 4'h0;
    check_register(SEL_R2, 16'h0001, "[REQ_STATUS_REGISTER_UPDATE] alu_flag_0_write_1");
    
    @(negedge mclk);
    alu_stat = 4'h0;
    alu_stat_wr = 4'h1;
    @(posedge mclk);
    #1;
    alu_stat_wr = 4'h0;
    check_register(SEL_R2, 16'h0000, "[REQ_STATUS_REGISTER_UPDATE] alu_flag_0_write_0");
    
    @(negedge mclk);
    alu_stat = 4'h2;
    alu_stat_wr = 4'h2;
    @(posedge mclk);
    #1;
    alu_stat_wr = 4'h0;
    check_register(SEL_R2, 16'h0002, "[REQ_STATUS_REGISTER_UPDATE] alu_flag_1_write_1");
    
    @(negedge mclk);
    alu_stat = 4'h0;
    alu_stat_wr = 4'h2;
    @(posedge mclk);
    #1;
    alu_stat_wr = 4'h0;
    check_register(SEL_R2, 16'h0000, "[REQ_STATUS_REGISTER_UPDATE] alu_flag_1_write_0");
    
    @(negedge mclk);
    alu_stat = 4'h4;
    alu_stat_wr = 4'h4;
    @(posedge mclk);
    #1;
    alu_stat_wr = 4'h0;
    check_register(SEL_R2, 16'h0004, "[REQ_STATUS_REGISTER_UPDATE] alu_flag_2_write_1");
    
    @(negedge mclk);
    alu_stat = 4'h0;
    alu_stat_wr = 4'h4;
    @(posedge mclk);
    #1;
    alu_stat_wr = 4'h0;
    check_register(SEL_R2, 16'h0000, "[REQ_STATUS_REGISTER_UPDATE] alu_flag_2_write_0");
    
    @(negedge mclk);
    alu_stat = 4'h8;
    alu_stat_wr = 4'h8;
    @(posedge mclk);
    #1;
    alu_stat_wr = 4'h0;
    check_register(SEL_R2, 16'h0008, "[REQ_STATUS_REGISTER_UPDATE] alu_flag_3_write_1");
    
    @(negedge mclk);
    alu_stat = 4'h0;
    alu_stat_wr = 4'h8;
    @(posedge mclk);
    #1;
    alu_stat_wr = 4'h0;
    check_register(SEL_R2, 16'h0000, "[REQ_STATUS_REGISTER_UPDATE] alu_flag_3_write_0");
    
    // [REQ_STATUS_REGISTER_UPDATE] Test ALU priority over SR write
    @(negedge mclk);
    inst_dest = SEL_R2;
    reg_dest_val = 16'h0000;
    reg_dest_wr = 1;
    reg_sr_wr = 1;
    alu_stat = 4'hF;
    alu_stat_wr = 4'hF;
    @(posedge mclk);
    #1;
    inst_dest = 16'h0000;
    reg_dest_wr = 0;
    reg_sr_wr = 0;
    alu_stat_wr = 4'h0;
    check_register(SEL_R2, 16'h000F, "[REQ_STATUS_REGISTER_UPDATE] alu_priority_over_sr_write");
    
    // [REQ_STATUS_OUTPUTS] Test status outputs
    write_sr(16'h00FF);
    check_status_outputs(16'h00FF, "[REQ_STATUS_OUTPUTS] status_flags_output");
    if (gie !== 1'b1) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] gie_output_set");
    if (cpuoff !== 1'b1) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff_output_set");
    if (oscoff !== 1'b1) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] oscoff_output_set");
    if (scg1 !== 1'b1) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] scg1_output_set");
    
    write_sr(16'h0000);
    check_status_outputs(16'h0000, "[REQ_STATUS_OUTPUTS] status_flags_clear");
    if (gie !== 1'b0) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] gie_output_clear");
    if (cpuoff !== 1'b0) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff_output_clear");
    if (oscoff !== 1'b0) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] oscoff_output_clear");
    if (scg1 !== 1'b0) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] scg1_output_clear");
    
    // [REQ_STATUS_OUTPUTS] Test immediate CPUOFF write
    @(negedge mclk);
    inst_dest = SEL_R2;
    reg_dest_val = 16'h0010;
    reg_dest_wr = 1;
    reg_sr_wr = 1;
    #1;
    if (cpuoff !== 1'b1) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff_immediate_write");
    @(posedge mclk);
    #1;
    inst_dest = 16'h0000;
    reg_dest_wr = 0;
    reg_sr_wr = 0;
    
    // [REQ_SOURCE_READ] Test source reads
    pc = 16'h1234;
    @(negedge mclk);
    #1;
    check_src_read(SEL_R0, 16'h1234, "[REQ_SOURCE_READ] read_r0");
    
    write_register(SEL_R2, 16'hABCD, 0);
    check_src_read(SEL_R2, 16'hABCD, "[REQ_SOURCE_READ] read_r2");
    
    write_register(SEL_R15, 16'h5678, 0);
    check_src_read(SEL_R15, 16'h5678, "[REQ_SOURCE_READ] read_r15");
    
    write_register(SEL_R1, 16'h1111, 0);
    check_src_read(SEL_R1, 16'h1111, "[REQ_SOURCE_READ] read_r1");
    
    write_register(SEL_R3, 16'h2222, 0);
    check_src_read(SEL_R3, 16'h2222, "[REQ_SOURCE_READ] read_r3");
    
    write_register(SEL_R4, 16'h3333, 0);
    check_src_read(SEL_R4, 16'h3333, "[REQ_SOURCE_READ] read_r4");
    
    write_register(SEL_R5, 16'h4444, 0);
    check_src_read(SEL_R5, 16'h4444, "[REQ_SOURCE_READ] read_r5");
    
    write_register(SEL_R6, 16'h5555, 0);
    check_src_read(SEL_R6, 16'h5555, "[REQ_SOURCE_READ] read_r6");
    
    write_register(SEL_R7, 16'h6666, 0);
    check_src_read(SEL_R7, 16'h6666, "[REQ_SOURCE_READ] read_r7");
    
    write_register(SEL_R8, 16'h7777, 0);
    check_src_read(SEL_R8, 16'h7777, "[REQ_SOURCE_READ] read_r8");
    
    write_register(SEL_R9, 16'h8888, 0);
    check_src_read(SEL_R9, 16'h8888, "[REQ_SOURCE_READ] read_r9");
    
    write_register(SEL_R10, 16'h9999, 0);
    check_src_read(SEL_R10, 16'h9999, "[REQ_SOURCE_READ] read_r10");
    
    write_register(SEL_R11, 16'hAAAA, 0);
    check_src_read(SEL_R11, 16'hAAAA, "[REQ_SOURCE_READ] read_r11");
    
    write_register(SEL_R12, 16'hBBBB, 0);
    check_src_read(SEL_R12, 16'hBBBB, "[REQ_SOURCE_READ] read_r12");
    
    write_register(SEL_R13, 16'hCCCC, 0);
    check_src_read(SEL_R13, 16'hCCCC, "[REQ_SOURCE_READ] read_r13");
    
    write_register(SEL_R14, 16'hDDDD, 0);
    check_src_read(SEL_R14, 16'hDDDD, "[REQ_SOURCE_READ] read_r14");
    
    // [REQ_SOURCE_READ] Test read with SR clear
    @(negedge mclk);
    inst_src = SEL_R2;
    reg_sr_clr = 1;
    #1;
    if (reg_src !== 16'h0000) $fatal(1, "FAIL: [REQ_SOURCE_READ] read_with_sr_clr");
    reg_sr_clr = 0;
    inst_src = 16'h0000;
    
    // [REQ_DESTINATION_READ] Test destination reads
    pc = 16'h5678;
    @(negedge mclk);
    #1;
    check_dest_read(SEL_R0, 16'h5678, "[REQ_DESTINATION_READ] read_dest_r0");
    
    write_register(SEL_R2, 16'hABCD, 0);
    check_dest_read(SEL_R2, 16'hABCD, "[REQ_DESTINATION_READ] read_dest_r2");
    
    write_register(SEL_R15, 16'h5678, 0);
    check_dest_read(SEL_R15, 16'h5678, "[REQ_DESTINATION_READ] read_dest_r15");
    
    write_register(SEL_R1, 16'h1111, 0);
    check_dest_read(SEL_R1, 16'h1111, "[REQ_DESTINATION_READ] read_dest_r1");
    
    write_register(SEL_R3, 16'h2222, 0);
    check_dest_read(SEL_R3, 16'h2222, "[REQ_DESTINATION_READ] read_dest_r3");
    
    write_register(SEL_R4, 16'h3333, 0);
    check_dest_read(SEL_R4, 16'h3333, "[REQ_DESTINATION_READ] read_dest_r4");
    
    write_register(SEL_R5, 16'h4444, 0);
    check_dest_read(SEL_R5, 16'h4444, "[REQ_DESTINATION_READ] read_dest_r5");
    
    write_register(SEL_R6, 16'h5555, 0);
    check_dest_read(SEL_R6, 16'h5555, "[REQ_DESTINATION_READ] read_dest_r6");
    
    write_register(SEL_R7, 16'h6666, 0);
    check_dest_read(SEL_R7, 16'h6666, "[REQ_DESTINATION_READ] read_dest_r7");
    
    write_register(SEL_R8, 16'h7777, 0);
    check_dest_read(SEL_R8, 16'h7777, "[REQ_DESTINATION_READ] read_dest_r8");
    
    write_register(SEL_R9, 16'h8888, 0);
    check_dest_read(SEL_R9, 16'h8888, "[REQ_DESTINATION_READ] read_dest_r9");
    
    write_register(SEL_R10, 16'h9999, 0);
    check_dest_read(SEL_R10, 16'h9999, "[REQ_DESTINATION_READ] read_dest_r10");
    
    write_register(SEL_R11, 16'hAAAA, 0);
    check_dest_read(SEL_R11, 16'hAAAA, "[REQ_DESTINATION_READ] read_dest_r11");
    
    write_register(SEL_R12, 16'hBBBB, 0);
    check_dest_read(SEL_R12, 16'hBBBB, "[REQ_DESTINATION_READ] read_dest_r12");
    
    write_register(SEL_R13, 16'hCCCC, 0);
    check_dest_read(SEL_R13, 16'hCCCC, "[REQ_DESTINATION_READ] read_dest_r13");
    
    write_register(SEL_R14, 16'hDDDD, 0);
    check_dest_read(SEL_R14, 16'hDDDD, "[REQ_DESTINATION_READ] read_dest_r14");
    
    // [REQ_PC_SWITCH] Test PC switch
    @(negedge mclk);
    inst_dest = SEL_R0;
    reg_dest_val = 16'h1234;
    reg_dest_wr = 1;
    #1;
    if (pc_sw !== 16'h1234) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_write_active - pc_sw");
    if (pc_sw_wr !== 1'b1) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_write_active - pc_sw_wr");
    @(posedge mclk);
    #1;
    inst_dest = 16'h0000;
    reg_dest_wr = 0;
    
    // [REQ_PC_SWITCH] Test PC call
    @(negedge mclk);
    reg_pc_call = 1;
    reg_dest_val = 16'h5678;
    #1;
    if (pc_sw !== 16'h5678) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_call_active - pc_sw");
    if (pc_sw_wr !== 1'b1) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_call_active - pc_sw_wr");
    @(posedge mclk);
    #1;
    reg_pc_call = 0;
    
    // [REQ_PC_SWITCH] Test PC write byte mode
    @(negedge mclk);
    inst_dest = SEL_R0;
    reg_dest_val = 16'hFFAB;
    reg_dest_wr = 1;
    inst_bw = 1;
    #1;
    if (pc_sw !== 16'h00AB) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_write_byte_mode");
    @(posedge mclk);
    #1;
    inst_dest = 16'h0000;
    reg_dest_wr = 0;
    inst_bw = 0;
    
    // [REQ_PC_SWITCH] Test PC write word mode
    @(negedge mclk);
    inst_dest = SEL_R0;
    reg_dest_val = 16'hABCD;
    reg_dest_wr = 1;
    inst_bw = 0;
    #1;
    if (pc_sw !== 16'hABCD) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_write_word_mode");
    @(posedge mclk);
    #1;
    inst_dest = 16'h0000;
    reg_dest_wr = 0;
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
