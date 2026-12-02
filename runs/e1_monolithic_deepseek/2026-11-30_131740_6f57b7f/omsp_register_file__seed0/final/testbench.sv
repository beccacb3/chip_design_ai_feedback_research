`timescale 1ns/1ps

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

// Expected values
logic [15:0] expected_regs [0:15];
logic [15:0] expected_pc;
logic [3:0]  expected_status;
logic        expected_cpuoff, expected_gie, expected_oscoff, expected_scg1;

// Clock generation
initial mclk = 0;
always #5 mclk = ~mclk;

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

// Initialize all signals
initial begin
    // Initialize inputs
    alu_stat = 4'b0;
    alu_stat_wr = 4'b0;
    inst_bw = 0;
    inst_dest = 16'h0000;
    inst_src = 16'h0000;
    pc = 16'h0000;
    puc = 0;
    reg_dest_val = 16'h0000;
    reg_dest_wr = 0;
    reg_pc_call = 0;
    reg_sp_val = 16'h0000;
    reg_sp_wr = 0;
    reg_sr_wr = 0;
    reg_sr_clr = 0;
    reg_incr = 0;
    
    // Initialize expected values
    for (int i = 0; i < 16; i++) expected_regs[i] = 16'h0000;
    expected_pc = 16'h0000;
    expected_status = 4'b0000;
    expected_cpuoff = 0;
    expected_gie = 0;
    expected_oscoff = 0;
    expected_scg1 = 0;
    
    // Apply reset
    @(negedge mclk);
    puc = 1;
    @(posedge mclk);
    @(negedge mclk);
    puc = 0;
    @(negedge mclk);
    
    // Check reset values
    check_reset();
    
    // Run tests
    test_general_register_write();
    test_byte_write();
    test_word_write();
    test_register_increment();
    test_status_register_update();
    test_status_register_clear();
    test_pc_write();
    test_pc_call();
    test_sp_write();
    test_register_read();
    test_status_outputs();
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Task: Check reset values
task check_reset();
    begin
        if (reg_dest !== 16'h0000) $fatal(1, "FAIL: reg_dest not zero after reset");
        if (reg_src !== 16'h0000) $fatal(1, "FAIL: reg_src not zero after reset");
        if (status !== 4'b0000) $fatal(1, "FAIL: status not zero after reset");
        if (cpuoff !== 0) $fatal(1, "FAIL: cpuoff not zero after reset");
        if (gie !== 0) $fatal(1, "FAIL: gie not zero after reset");
        if (oscoff !== 0) $fatal(1, "FAIL: oscoff not zero after reset");
        if (scg1 !== 0) $fatal(1, "FAIL: scg1 not zero after reset");
        if (pc_sw !== 16'h0000) $fatal(1, "FAIL: pc_sw not zero after reset");
        if (pc_sw_wr !== 0) $fatal(1, "FAIL: pc_sw_wr not zero after reset");
    end
endtask

// Task: Write to general register
task write_register(input [3:0] reg_num, input [15:0] value, input byte_op);
    begin
        @(negedge mclk);
        inst_dest = 16'h0001 << reg_num;
        reg_dest_val = value;
        reg_dest_wr = 1;
        inst_bw = byte_op;
        @(posedge mclk);
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        @(negedge mclk);
        // Wait for write to fully settle before updating expected
        @(negedge mclk);
        if (byte_op) begin
            expected_regs[reg_num] = {8'h00, value[7:0]};
        end else begin
            expected_regs[reg_num] = value;
        end
    end
endtask

// Task: Read register and check
task check_register_read(input [3:0] reg_num);
    begin
        @(negedge mclk);
        inst_dest = 16'h0001 << reg_num;
        inst_src = 16'h0001 << reg_num;
        @(posedge mclk);
        @(negedge mclk);
        if (reg_dest !== expected_regs[reg_num]) 
            $fatal(1, "FAIL: reg_dest mismatch for R%0d, expected %h, got %h", reg_num, expected_regs[reg_num], reg_dest);
        if (reg_src !== expected_regs[reg_num]) 
            $fatal(1, "FAIL: reg_src mismatch for R%0d, expected %h, got %h", reg_num, expected_regs[reg_num], reg_src);
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        @(negedge mclk);
    end
endtask

// Test: General register write and read
task test_general_register_write();
    begin
        $display("Testing general register write/read...");
        // Write to R1-R15
        for (int i = 1; i < 16; i++) begin
            write_register(i[3:0], 16'hA500 + i, 0);
            check_register_read(i[3:0]);
        end
        // Test overwrite
        write_register(4'h3, 16'h1234, 0);
        check_register_read(4'h3);
        write_register(4'h3, 16'h5678, 0);
        check_register_read(4'h3);
    end
endtask

// Test: Byte write operation
task test_byte_write();
    begin
        $display("Testing byte write...");
        // Write word then byte
        write_register(4'h5, 16'hABCD, 0);
        write_register(4'h5, 16'h00FF, 1);
        check_register_read(4'h5);
        if (expected_regs[5] !== 16'h00FF) 
            $fatal(1, "FAIL: Byte write upper bits not zeroed");
        
        // Test byte write with non-zero upper bits
        write_register(4'h6, 16'h1234, 0);
        write_register(4'h6, 16'hFF56, 1);
        check_register_read(4'h6);
        if (expected_regs[6] !== 16'h0056) 
            $fatal(1, "FAIL: Byte write upper bits not zeroed");
    end
endtask

// Test: Word write operation
task test_word_write();
    begin
        $display("Testing word write...");
        write_register(4'h7, 16'hFFFF, 0);
        check_register_read(4'h7);
        write_register(4'h7, 16'h0000, 0);
        check_register_read(4'h7);
        write_register(4'h7, 16'h8000, 0);
        check_register_read(4'h7);
    end
endtask

// Test: Register increment
task test_register_increment();
    begin
        $display("Testing register increment...");
        // Word increment
        write_register(4'h8, 16'h0001, 0);
        @(negedge mclk);
        inst_src = 16'h0001 << 8;
        reg_incr = 1;
        inst_bw = 0;
        @(posedge mclk);
        @(negedge mclk);
        reg_incr = 0;
        inst_src = 16'h0000;
        @(negedge mclk);
        @(negedge mclk);
        expected_regs[8] = 16'h0003;
        check_register_read(4'h8);
        
        // Byte increment
        write_register(4'h9, 16'h00FF, 0);
        @(negedge mclk);
        inst_src = 16'h0001 << 9;
        reg_incr = 1;
        inst_bw = 1;
        @(posedge mclk);
        @(negedge mclk);
        reg_incr = 0;
        inst_src = 16'h0000;
        @(negedge mclk);
        @(negedge mclk);
        expected_regs[9] = 16'h0100;
        check_register_read(4'h9);
        
        // Increment with overflow
        write_register(4'hA, 16'hFFFF, 0);
        @(negedge mclk);
        inst_src = 16'h0001 << 10;
        reg_incr = 1;
        inst_bw = 0;
        @(posedge mclk);
        @(negedge mclk);
        reg_incr = 0;
        inst_src = 16'h0000;
        @(negedge mclk);
        @(negedge mclk);
        expected_regs[10] = 16'h0001;
        check_register_read(4'hA);
    end
endtask

// Test: Status register update
task test_status_register_update();
    begin
        $display("Testing status register update...");
        // Write status register directly
        @(negedge mclk);
        inst_dest = 16'h0004; // R2
        reg_dest_val = 16'h0008; // Set V flag
        reg_dest_wr = 1;
        @(posedge mclk);
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        @(negedge mclk);
        @(negedge mclk);
        expected_regs[2] = 16'h0008;
        expected_status = 4'b1000;
        check_status_outputs();
        
        // Update via ALU status
        @(negedge mclk);
        alu_stat = 4'b0110; // C=0, Z=1, N=1, V=0
        alu_stat_wr = 4'b1111;
        reg_sr_wr = 1;
        @(posedge mclk);
        @(negedge mclk);
        reg_sr_wr = 0;
        alu_stat_wr = 4'b0000;
        @(negedge mclk);
        @(negedge mclk);
        expected_status = 4'b0110;
        expected_regs[2] = {12'h000, 4'b0110};
        check_status_outputs();
        
        // Partial update - only Z flag
        @(negedge mclk);
        alu_stat = 4'b0001; // Z=1
        alu_stat_wr = 4'b0010; // Only update Z
        reg_sr_wr = 1;
        @(posedge mclk);
        @(negedge mclk);
        reg_sr_wr = 0;
        alu_stat_wr = 4'b0000;
        @(negedge mclk);
        @(negedge mclk);
        expected_status = 4'b0011; // N=1, Z=1
        expected_regs[2] = {12'h000, 4'b0011};
        check_status_outputs();
    end
endtask

// Test: Status register clear
task test_status_register_clear();
    begin
        $display("Testing status register clear...");
        // Set some flags first
        @(negedge mclk);
        alu_stat = 4'b1111;
        alu_stat_wr = 4'b1111;
        reg_sr_wr = 1;
        @(posedge mclk);
        @(negedge mclk);
        reg_sr_wr = 0;
        alu_stat_wr = 4'b0000;
        @(negedge mclk);
        @(negedge mclk);
        expected_status = 4'b1111;
        check_status_outputs();
        
        // Clear status register
        @(negedge mclk);
        reg_sr_clr = 1;
        @(posedge mclk);
        @(negedge mclk);
        reg_sr_clr = 0;
        @(negedge mclk);
        @(negedge mclk);
        expected_status = 4'b0000;
        expected_regs[2] = 16'h0000;
        check_status_outputs();
    end
endtask

// Test: PC write
task test_pc_write();
    begin
        $display("Testing PC write...");
        // Write to PC via reg_dest
        @(negedge mclk);
        inst_dest = 16'h0001; // R0
        reg_dest_val = 16'h1234;
        reg_dest_wr = 1;
        @(posedge mclk);
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        @(negedge mclk);
        @(negedge mclk);
        expected_pc = 16'h1234;
        expected_regs[0] = 16'h1234;
        check_pc_outputs();
        
        // PC should not be affected by normal register writes
        write_register(4'h1, 16'hAAAA, 0);
        if (expected_pc !== 16'h1234) 
            $fatal(1, "FAIL: PC changed by normal register write");
    end
endtask

// Test: PC call
task test_pc_call();
    begin
        $display("Testing PC call...");
        @(negedge mclk);
        pc = 16'h2000;
        reg_pc_call = 1;
        reg_dest_val = 16'h3000;
        @(posedge mclk);
        @(negedge mclk);
        reg_pc_call = 0;
        @(negedge mclk);
        @(negedge mclk);
        expected_pc = 16'h3000;
        expected_regs[0] = 16'h3000;
        check_pc_outputs();
        if (pc_sw_wr !== 1) 
            $fatal(1, "FAIL: pc_sw_wr not set during call");
        if (pc_sw !== 16'h3000) 
            $fatal(1, "FAIL: pc_sw not set during call");
    end
endtask

// Test: SP write
task test_sp_write();
    begin
        $display("Testing SP write...");
        @(negedge mclk);
        reg_sp_val = 16'h4000;
        reg_sp_wr = 1;
        @(posedge mclk);
        @(negedge mclk);
        reg_sp_wr = 0;
        @(negedge mclk);
        @(negedge mclk);
        expected_regs[1] = 16'h4000;
        check_register_read(4'h1);
        
        // Test SP write with byte operation
        @(negedge mclk);
        reg_sp_val = 16'hFF56;
        reg_sp_wr = 1;
        inst_bw = 1;
        @(posedge mclk);
        @(negedge mclk);
        reg_sp_wr = 0;
        inst_bw = 0;
        @(negedge mclk);
        @(negedge mclk);
        expected_regs[1] = 16'h0056;
        check_register_read(4'h1);
    end
endtask

// Test: Register read
task test_register_read();
    begin
        $display("Testing register read...");
        // Test reading all registers
        for (int i = 0; i < 16; i++) begin
            check_register_read(i[3:0]);
        end
        
        // Test simultaneous read of different registers
        write_register(4'hB, 16'h1111, 0);
        write_register(4'hC, 16'h2222, 0);
        @(negedge mclk);
        inst_dest = 16'h0800; // R11
        inst_src = 16'h1000; // R12
        @(posedge mclk);
        @(negedge mclk);
        if (reg_dest !== 16'h1111) 
            $fatal(1, "FAIL: reg_dest read mismatch");
        if (reg_src !== 16'h2222) 
            $fatal(1, "FAIL: reg_src read mismatch");
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        @(negedge mclk);
    end
endtask

// Test: Status outputs
task test_status_outputs();
    begin
        $display("Testing status outputs...");
        // Set status with all flags
        @(negedge mclk);
        alu_stat = 4'b1111;
        alu_stat_wr = 4'b1111;
        reg_sr_wr = 1;
        @(posedge mclk);
        @(negedge mclk);
        reg_sr_wr = 0;
        alu_stat_wr = 4'b0000;
        @(negedge mclk);
        @(negedge mclk);
        expected_status = 4'b1111;
        expected_regs[2] = 16'h000F;
        
        // Check control outputs
        if (cpuoff !== 1) $fatal(1, "FAIL: cpuoff not set");
        if (gie !== 1) $fatal(1, "FAIL: gie not set");
        if (oscoff !== 1) $fatal(1, "FAIL: oscoff not set");
        if (scg1 !== 1) $fatal(1, "FAIL: scg1 not set");
        
        // Clear status
        @(negedge mclk);
        reg_sr_clr = 1;
        @(posedge mclk);
        @(negedge mclk);
        reg_sr_clr = 0;
        @(negedge mclk);
        @(negedge mclk);
        expected_status = 4'b0000;
        
        if (cpuoff !== 0) $fatal(1, "FAIL: cpuoff not cleared");
        if (gie !== 0) $fatal(1, "FAIL: gie not cleared");
        if (oscoff !== 0) $fatal(1, "FAIL: oscoff not cleared");
        if (scg1 !== 0) $fatal(1, "FAIL: scg1 not cleared");
    end
endtask

// Task: Check status outputs
task check_status_outputs();
    begin
        if (status !== expected_status) 
            $fatal(1, "FAIL: status mismatch, expected %b, got %b", expected_status, status);
        // Check control bits
        if (cpuoff !== expected_status[0]) 
            $fatal(1, "FAIL: cpuoff mismatch");
        if (gie !== expected_status[3]) 
            $fatal(1, "FAIL: gie mismatch");
        if (oscoff !== expected_status[1]) 
            $fatal(1, "FAIL: oscoff mismatch");
        if (scg1 !== expected_status[2]) 
            $fatal(1, "FAIL: scg1 mismatch");
    end
endtask

// Task: Check PC outputs
task check_pc_outputs();
    begin
        if (reg_dest !== expected_pc) 
            $fatal(1, "FAIL: PC not reflected in reg_dest");
        if (reg_src !== expected_pc) 
            $fatal(1, "FAIL: PC not reflected in reg_src");
    end
endtask

endmodule
