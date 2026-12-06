`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
    // DUT signals
    logic        cpuoff, gie, oscoff, scg1;
    logic [15:0] pc_sw;
    logic        pc_sw_wr;
    logic [15:0] reg_dest, reg_src;
    logic  [3:0] status;
    logic  [3:0] alu_stat;
    logic  [3:0] alu_stat_wr;
    logic        inst_bw;
    logic [15:0] inst_dest, inst_src;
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

    // Task to apply reset
    task apply_reset();
        puc = 1;
        @(negedge mclk);
        @(negedge mclk);
        puc = 0;
        @(negedge mclk);
    endtask

    // Task to check reset state
    task check_reset_state(input string scenario);
        // Check status register outputs
        if (status !== 4'b0000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: status not cleared, got %04b", scenario, status); end
        if (cpuoff !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: cpuoff not cleared", scenario); end
        if (gie !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: gie not cleared", scenario); end
        if (oscoff !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: oscoff not cleared", scenario); end
        if (scg1 !== 0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: scg1 not cleared", scenario); end
        
        // Check all registers r1-r15 through source port
        for (int i = 1; i <= 15; i++) begin
            inst_src = 16'b1 << i;
            @(negedge mclk);
            if (reg_src !== 16'h0000)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: r%0d not cleared, got %04h", scenario, i, reg_src); end
        end
        
        // Check through dest port
        for (int i = 1; i <= 15; i++) begin
            inst_dest = 16'b1 << i;
            @(negedge mclk);
            if (reg_dest !== 16'h0000)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s: r%0d not cleared via dest, got %04h", scenario, i, reg_dest); end
        end
        
        // Reset select signals
        inst_src = 16'h0000;
        inst_dest = 16'h0000;
    endtask

    // Task to write a register
    task write_register(input int reg_num, input [15:0] value);
        inst_dest = 16'b1 << reg_num;
        reg_dest_val = value;
        reg_dest_wr = 1;
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
    endtask

    // Task to write status register
    task write_status(input [15:0] value);
        reg_sr_wr = 1;
        reg_dest_val = value;
        inst_dest = 16'b0100; // r2
        @(negedge mclk);
        reg_sr_wr = 0;
        inst_dest = 16'h0000;
    endtask

    // Test scenarios
    initial begin
        // Initialize all inputs
        alu_stat = 4'b0000;
        alu_stat_wr = 4'b0000;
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

        // Wait for initial reset
        @(negedge mclk);
        apply_reset();
        check_reset_state("puc_asserted");

        // Scenario: puc_with_dest_write
        // Write some values to registers, then reset
        write_register(1, 16'h1234);
        write_register(5, 16'hABCD);
        write_register(15, 16'hFFFF);
        write_status(16'hF0F0);
        
        // Verify writes took effect
        inst_src = 16'b0000000000000010; // r1
        @(negedge mclk);
        if (reg_src !== 16'h1234)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] puc_with_dest_write: r1 write failed"); end
        
        inst_src = 16'b0000000000100000; // r5
        @(negedge mclk);
        if (reg_src !== 16'hABCD)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] puc_with_dest_write: r5 write failed"); end
        
        // Apply reset
        apply_reset();
        check_reset_state("puc_with_dest_write");

        // Scenario: puc_with_sr_write
        // Write status register with various values
        write_status(16'hFFFF);
        @(negedge mclk);
        if (status !== 4'b1111)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] puc_with_sr_write: status write failed"); end
        
        // Also write some general registers
        write_register(3, 16'hDEAD);
        write_register(7, 16'hBEEF);
        
        // Apply reset
        apply_reset();
        check_reset_state("puc_with_sr_write");

        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DEST_REGISTER_WRITE =====
module tb_REQ_DEST_REGISTER_WRITE;
    reg __req_done = 1'b0;
    // DUT signals
    logic cpuoff, gie, oscoff, scg1;
    logic [15:0] pc_sw;
    logic pc_sw_wr;
    logic [15:0] reg_dest, reg_src;
    logic [3:0] status;
    logic [3:0] alu_stat;
    logic [3:0] alu_stat_wr;
    logic inst_bw;
    logic [15:0] inst_dest, inst_src;
    logic mclk;
    logic [15:0] pc;
    logic puc;
    logic [15:0] reg_dest_val;
    logic reg_dest_wr;
    logic reg_pc_call;
    logic [15:0] reg_sp_val;
    logic reg_sp_wr;
    logic reg_sr_wr;
    logic reg_sr_clr;
    logic reg_incr;
    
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
    
    // Testbench variables
    logic [15:0] expected_dest;
    logic [15:0] expected_src;
    logic [15:0] test_value;
    logic [15:0] expected_value;
    int test_num;
    
    // Clock generation
    initial begin
        mclk = 0;
        forever #5 mclk = ~mclk;
    end
    
    // Task to reset DUT
    task reset_dut;
        begin
            puc = 1;
            alu_stat = 4'b0000;
            alu_stat_wr = 4'b0000;
            inst_bw = 0;
            inst_dest = 16'h0000;
            inst_src = 16'h0000;
            pc = 16'h0000;
            reg_dest_val = 16'h0000;
            reg_dest_wr = 0;
            reg_pc_call = 0;
            reg_sp_val = 16'h0000;
            reg_sp_wr = 0;
            reg_sr_wr = 0;
            reg_sr_clr = 0;
            reg_incr = 0;
            @(negedge mclk);
            puc = 0;
            @(negedge mclk);
        end
    endtask
    
    // Task to perform a write operation and check result
    task write_register;
        input [15:0] dest_sel;
        input [15:0] value;
        input bw;
        input [15:0] expected_result;
        input integer test_id;
        begin
            // Drive stimulus at negedge
            @(negedge mclk);
            inst_dest = dest_sel;
            reg_dest_val = value;
            inst_bw = bw;
            reg_dest_wr = 1;
            
            // Wait for posedge (write occurs) then negedge (output settles)
            @(posedge mclk);
            @(negedge mclk);
            
            // Sample output while inst_dest is still held
            if (reg_dest !== expected_result) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] test %0d: expected %h, got %h", test_id, expected_result, reg_dest); end
            end
            
            // Deassert write and clear inst_dest
            reg_dest_wr = 0;
            inst_dest = 16'h0000;
            @(negedge mclk);
        end
    endtask
    
    // Task to test a specific register
    task test_register;
        input integer reg_num;
        input [15:0] test_val;
        input bw;
        input integer test_id;
        logic [15:0] expected;
        logic [15:0] dest_sel;
        begin
            dest_sel = 16'h0001 << reg_num;
            if (bw) begin
                expected = {8'h00, test_val[7:0]};
            end else begin
                expected = test_val;
            end
            // Special handling for r1 (stack pointer) - bit 0 masked
            if (reg_num == 1) begin
                expected[0] = 0;
            end
            write_register(dest_sel, test_val, bw, expected, test_id);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all signals
        alu_stat = 4'b0000;
        alu_stat_wr = 4'b0000;
        inst_bw = 0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        mclk = 0;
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
        
        // Reset
        reset_dut();
        
        // Test word writes for registers r1, r3-r15
        test_register(1, 16'h1234, 0, 1);
        test_register(3, 16'hABCD, 0, 2);
        test_register(4, 16'h5678, 0, 3);
        test_register(5, 16'h9ABC, 0, 4);
        test_register(6, 16'hDEF0, 0, 5);
        test_register(7, 16'h1234, 0, 6);
        test_register(8, 16'h5678, 0, 7);
        test_register(9, 16'h9ABC, 0, 8);
        test_register(10, 16'hDEF0, 0, 9);
        test_register(11, 16'h1234, 0, 10);
        test_register(12, 16'h5678, 0, 11);
        test_register(13, 16'h9ABC, 0, 12);
        test_register(14, 16'hDEF0, 0, 13);
        test_register(15, 16'h1234, 0, 14);
        
        // Test byte writes for registers r1, r3-r15
        test_register(1, 16'h12FF, 1, 15);
        test_register(3, 16'hAB7F, 1, 16);
        test_register(4, 16'h56A5, 1, 17);
        test_register(5, 16'h9A3C, 1, 18);
        test_register(6, 16'hDE5A, 1, 19);
        test_register(7, 16'h12F0, 1, 20);
        test_register(8, 16'h56AB, 1, 21);
        test_register(9, 16'h9AFF, 1, 22);
        test_register(10, 16'hDE01, 1, 23);
        test_register(11, 16'h12CD, 1, 24);
        test_register(12, 16'h56EF, 1, 25);
        test_register(13, 16'h9A12, 1, 26);
        test_register(14, 16'hDE34, 1, 27);
        test_register(15, 16'h1256, 1, 28);
        
        // Test byte write with nonzero upper byte
        write_register(16'h0008, 16'hAB7F, 1, 16'h007F, 29);
        
        // Test odd stack pointer destination (r1 with odd value)
        write_register(16'h0002, 16'h1235, 0, 16'h1234, 30);
        
        // All tests passed
        $display("PASS: [REQ_DEST_REGISTER_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_STACK_POINTER_WRITE =====
module tb_REQ_STACK_POINTER_WRITE;
    reg __req_done = 1'b0;
    // DUT signals
    logic        cpuoff, gie, oscoff, scg1;
    logic [15:0] pc_sw;
    logic        pc_sw_wr;
    logic [15:0] reg_dest, reg_src;
    logic  [3:0] status;
    logic  [3:0] alu_stat;
    logic  [3:0] alu_stat_wr;
    logic        inst_bw;
    logic [15:0] inst_dest, inst_src;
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

    // Task to apply stimulus and wait for rising edge
    task apply_stimulus();
        @(negedge mclk);
    endtask

    // Task to check SP value via reg_dest output
    task check_sp_value(input [15:0] expected, input string test_name);
        // Set inst_dest to select R1 (SP)
        @(negedge mclk);
        inst_dest = 16'h0002;
        @(negedge mclk); // Allow combinational settling
        if (reg_dest !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] %s failed, expected 0x%04h, got 0x%04h", 
                   test_name, expected, reg_dest); end
        end
        inst_dest = 16'h0000;
    endtask

    initial begin
        // Initialize all inputs
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        inst_bw = 0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        pc = 16'h0000;
        puc = 1;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;

        // Reset
        apply_stimulus();
        puc = 0;
        apply_stimulus();

        // Test 1: sp_write_active - basic SP write
        apply_stimulus();
        reg_sp_val = 16'h1234;
        reg_sp_wr = 1;
        apply_stimulus(); // Rising edge captures write
        reg_sp_wr = 0;
        check_sp_value(16'h1234, "SP write active");

        // Test 2: sp_write_odd_value - odd value should have bit 0 masked
        apply_stimulus();
        reg_sp_val = 16'h1235;
        reg_sp_wr = 1;
        apply_stimulus();
        reg_sp_wr = 0;
        check_sp_value(16'h1234, "SP write odd value");

        // Test 3: sp_write_with_increment - SP write takes priority over increment
        apply_stimulus();
        inst_src = 16'h0002; // R1
        reg_incr = 1;
        reg_sp_val = 16'h2000;
        reg_sp_wr = 1;
        apply_stimulus();
        reg_sp_wr = 0;
        reg_incr = 0;
        inst_src = 16'h0000;
        check_sp_value(16'h2000, "SP write with increment");

        // Test 4: destination_write_priority - destination write takes priority over SP write
        apply_stimulus();
        inst_dest = 16'h0002; // R1
        reg_dest_val = 16'h3000;
        reg_dest_wr = 1;
        reg_sp_val = 16'h4000;
        reg_sp_wr = 1;
        apply_stimulus();
        reg_dest_wr = 0;
        reg_sp_wr = 0;
        inst_dest = 16'h0000;
        check_sp_value(16'h3000, "Destination write priority");

        // Test 5: Reset priority - reset takes priority over SP write
        apply_stimulus();
        reg_sp_val = 16'h5000;
        reg_sp_wr = 1;
        puc = 1;
        apply_stimulus();
        puc = 0;
        reg_sp_wr = 0;
        check_sp_value(16'h0000, "Reset priority");

        $display("PASS: [REQ_STACK_POINTER_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_STATUS_OUTPUTS =====
module tb_REQ_STATUS_OUTPUTS;
    reg __req_done = 1'b0;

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
  logic        mclk = 0;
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
  always #5 mclk = ~mclk;

  // Test state
  logic [15:0] expected_r2;
  logic [15:0] expected_r1;
  logic [15:0] expected_r0;
  logic [15:0] expected_r3;
  logic [15:0] expected_r4;
  logic [15:0] expected_r5;
  logic [15:0] expected_r6;
  logic [15:0] expected_r7;
  logic [15:0] expected_r8;
  logic [15:0] expected_r9;
  logic [15:0] expected_r10;
  logic [15:0] expected_r11;
  logic [15:0] expected_r12;
  logic [15:0] expected_r13;
  logic [15:0] expected_r14;
  logic [15:0] expected_r15;

  // Helper task to apply reset
  task apply_reset();
    begin
      puc = 1;
      alu_stat = 4'b0;
      alu_stat_wr = 4'b0;
      inst_bw = 0;
      inst_dest = 16'h0000;
      inst_src = 16'h0000;
      pc = 16'h0000;
      reg_dest_val = 16'h0000;
      reg_dest_wr = 0;
      reg_pc_call = 0;
      reg_sp_val = 16'h0000;
      reg_sp_wr = 0;
      reg_sr_wr = 0;
      reg_sr_clr = 0;
      reg_incr = 0;
      @(negedge mclk);
      puc = 0;
      @(negedge mclk);
      // Initialize expected values
      expected_r0 = 16'h0000;
      expected_r1 = 16'h0000;
      expected_r2 = 16'h0000;
      expected_r3 = 16'h0000;
      expected_r4 = 16'h0000;
      expected_r5 = 16'h0000;
      expected_r6 = 16'h0000;
      expected_r7 = 16'h0000;
      expected_r8 = 16'h0000;
      expected_r9 = 16'h0000;
      expected_r10 = 16'h0000;
      expected_r11 = 16'h0000;
      expected_r12 = 16'h0000;
      expected_r13 = 16'h0000;
      expected_r14 = 16'h0000;
      expected_r15 = 16'h0000;
    end
  endtask

  // Task to write to status register (r2) via reg_dest_wr
  task write_r2(input [15:0] value);
    begin
      @(negedge mclk);
      inst_dest = 16'h0004; // r2
      reg_dest_val = value;
      reg_dest_wr = 1;
      @(negedge mclk);
      reg_dest_wr = 0;
      inst_dest = 16'h0000;
      expected_r2 = value;
      // Update expected outputs
      #1;
      check_status_outputs();
    end
  endtask

  // Task to write to status register via reg_sr_wr
  task write_sr(input [15:0] value);
    begin
      @(negedge mclk);
      reg_sr_wr = 1;
      reg_dest_val = value;
      @(negedge mclk);
      reg_sr_wr = 0;
      expected_r2 = value;
      #1;
      check_status_outputs();
    end
  endtask

  // Task to clear status register
  task clear_sr();
    begin
      @(negedge mclk);
      reg_sr_clr = 1;
      @(negedge mclk);
      reg_sr_clr = 0;
      expected_r2 = 16'h0000;
      #1;
      check_status_outputs();
    end
  endtask

  // Task to check status outputs
  task check_status_outputs();
    begin
      // Check status flags (V, N, Z, C)
      if (status[3] !== expected_r2[8]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] status V flag mismatch: expected %b, got %b", expected_r2[8], status[3]); end
      end
      if (status[2] !== expected_r2[2]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] status N flag mismatch: expected %b, got %b", expected_r2[2], status[2]); end
      end
      if (status[1] !== expected_r2[1]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] status Z flag mismatch: expected %b, got %b", expected_r2[1], status[1]); end
      end
      if (status[0] !== expected_r2[0]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] status C flag mismatch: expected %b, got %b", expected_r2[0], status[0]); end
      end
      // Check gie (bit 3)
      if (gie !== expected_r2[3]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] gie mismatch: expected %b, got %b", expected_r2[3], gie); end
      end
      // Check cpuoff (bit 4)
      if (cpuoff !== expected_r2[4]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff mismatch: expected %b, got %b", expected_r2[4], cpuoff); end
      end
      // Check oscoff (bit 5)
      if (oscoff !== expected_r2[5]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] oscoff mismatch: expected %b, got %b", expected_r2[5], oscoff); end
      end
      // Check scg1 (bit 7)
      if (scg1 !== expected_r2[7]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] scg1 mismatch: expected %b, got %b", expected_r2[7], scg1); end
      end
    end
  endtask

  // Task to check cpuoff immediate write (when r2_wr is active)
  task check_cpuoff_immediate(input [15:0] value);
    begin
      @(negedge mclk);
      inst_dest = 16'h0004; // r2
      reg_dest_val = value;
      reg_dest_wr = 1;
      #1; // Let combinational logic settle
      // cpuoff should reflect bit 4 of the value being written
      if (cpuoff !== value[4]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff immediate write mismatch: expected %b, got %b", value[4], cpuoff); end
      end
      @(negedge mclk);
      reg_dest_wr = 0;
      inst_dest = 16'h0000;
      expected_r2 = value;
      #1;
      check_status_outputs();
    end
  endtask

  // Test sequence
  initial begin
    // Apply reset
    apply_reset();
    
    // Test 1: status_flags_output - Set all flags via ALU status write
    @(negedge mclk);
    alu_stat = 4'b1111; // V=1, N=1, Z=1, C=1
    alu_stat_wr = 4'b1111;
    @(negedge mclk);
    alu_stat_wr = 4'b0000;
    expected_r2[8] = 1; // V
    expected_r2[2] = 1; // N
    expected_r2[1] = 1; // Z
    expected_r2[0] = 1; // C
    #1;
    check_status_outputs();
    
    // Test 2: gie_output_set - Set GIE bit (bit 3)
    write_r2(16'h0008);
    
    // Test 3: cpuoff_output_set - Set CPUOFF bit (bit 4)
    write_r2(16'h0010);
    
    // Test 4: oscoff_output_set - Set OSCOFF bit (bit 5)
    write_r2(16'h0020);
    
    // Test 5: scg1_output_set - Set SCG1 bit (bit 7)
    write_r2(16'h0080);
    
    // Test 6: gie_output_clear - Clear GIE bit
    write_r2(16'h0000);
    
    // Test 7: cpuoff_output_clear - Clear CPUOFF bit
    write_r2(16'h0000);
    
    // Test 8: oscoff_output_clear - Clear OSCOFF bit
    write_r2(16'h0000);
    
    // Test 9: scg1_output_clear - Clear SCG1 bit
    write_r2(16'h0000);
    
    // Test 10: cpuoff_immediate_write - Check cpuoff reflects value during write
    check_cpuoff_immediate(16'h0010);
    
    // Test all bits together
    write_r2(16'h00B8); // V=1, N=1, Z=1, C=0, GIE=1, CPUOFF=1, OSCOFF=1, SCG1=1
    
    // Test selective ALU status write
    @(negedge mclk);
    alu_stat = 4'b1010; // V=1, N=0, Z=1, C=0
    alu_stat_wr = 4'b1010; // Write V and Z only
    @(negedge mclk);
    alu_stat_wr = 4'b0000;
    expected_r2[8] = 1; // V
    expected_r2[1] = 1; // Z
    #1;
    check_status_outputs();
    
    // Test status register clear
    clear_sr();
    
    // Test status register write via reg_sr_wr
    write_sr(16'h00B8);
    
    // Final check
    $display("PASS: [REQ_STATUS_OUTPUTS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_PC_SWITCH =====
module tb_REQ_PC_SWITCH;
    reg __req_done = 1'b0;
    // DUT signals
    logic        cpuoff, gie, oscoff, scg1;
    logic [15:0] pc_sw;
    logic        pc_sw_wr;
    logic [15:0] reg_dest, reg_src;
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

    // Testbench tasks
    task reset_dut();
        puc = 1;
        alu_stat = 4'b0;
        alu_stat_wr = 4'b0;
        inst_bw = 0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        pc = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        @(negedge mclk);
        puc = 0;
        @(negedge mclk);
    endtask

    task check_pc_sw(input logic [15:0] expected_val, input logic expected_wr, input string scenario);
        @(negedge mclk);
        if (pc_sw !== expected_val)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw mismatch. Expected %04h, got %04h", scenario, expected_val, pc_sw); end
        if (pc_sw_wr !== expected_wr)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr mismatch. Expected %b, got %b", scenario, expected_wr, pc_sw_wr); end
    endtask

    // Test scenarios
    initial begin
        // Scenario: pc_write_active
        reset_dut();
        inst_dest = 16'h0001; // r0 (PC)
        reg_dest_val = 16'h1234;
        reg_dest_wr = 1;
        reg_pc_call = 0;
        inst_bw = 0; // word mode
        @(negedge mclk);
        check_pc_sw(16'h1234, 1, "pc_write_active");

        // Scenario: pc_call_active
        reset_dut();
        inst_dest = 16'h0000; // not r0
        reg_dest_val = 16'h5678;
        reg_dest_wr = 0;
        reg_pc_call = 1;
        inst_bw = 0;
        @(negedge mclk);
        check_pc_sw(16'h5678, 1, "pc_call_active");

        // Scenario: pc_write_byte_mode
        reset_dut();
        inst_dest = 16'h0001; // r0 (PC)
        reg_dest_val = 16'hABCD;
        reg_dest_wr = 1;
        reg_pc_call = 0;
        inst_bw = 1; // byte mode
        @(negedge mclk);
        check_pc_sw(16'h00CD, 1, "pc_write_byte_mode");

        // Scenario: pc_write_word_mode
        reset_dut();
        inst_dest = 16'h0001; // r0 (PC)
        reg_dest_val = 16'hABCD;
        reg_dest_wr = 1;
        reg_pc_call = 0;
        inst_bw = 0; // word mode
        @(negedge mclk);
        check_pc_sw(16'hABCD, 1, "pc_write_word_mode");

        // Negative test: no write to PC
        reset_dut();
        inst_dest = 16'h0002; // r1, not r0
        reg_dest_val = 16'h1234;
        reg_dest_wr = 1;
        reg_pc_call = 0;
        inst_bw = 0;
        @(negedge mclk);
        check_pc_sw(16'h1234, 0, "no_pc_write");

        // Negative test: no write enable
        reset_dut();
        inst_dest = 16'h0001; // r0 (PC)
        reg_dest_val = 16'h1234;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        inst_bw = 0;
        @(negedge mclk);
        check_pc_sw(16'h1234, 0, "no_write_enable");

        $display("PASS: [REQ_PC_SWITCH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module omsp_register_file_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_DEST_REGISTER_WRITE u_REQ_DEST_REGISTER_WRITE();
    tb_REQ_STACK_POINTER_WRITE u_REQ_STACK_POINTER_WRITE();
    tb_REQ_STATUS_OUTPUTS u_REQ_STATUS_OUTPUTS();
    tb_REQ_PC_SWITCH u_REQ_PC_SWITCH();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_DEST_REGISTER_WRITE.__req_done && u_REQ_STACK_POINTER_WRITE.__req_done && u_REQ_STATUS_OUTPUTS.__req_done && u_REQ_PC_SWITCH.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
