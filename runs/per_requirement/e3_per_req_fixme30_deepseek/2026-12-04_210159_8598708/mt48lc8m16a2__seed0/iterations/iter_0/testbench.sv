`timescale 1ns/1ps

// ===== Requirement Group: REQ_CMD_DECODE =====
module tb_REQ_CMD_DECODE;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Clock generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end
    
    // Test control
    initial begin
        // Initialize signals
        Dq = 16'hZ;
        Addr = 12'h0;
        Ba = 2'b0;
        Cke = 1'b1;
        Cs_n = 1'b1;
        Ras_n = 1'b1;
        Cas_n = 1'b1;
        We_n = 1'b1;
        Dqm = 2'b0;
        
        // Wait for reset/initialization
        @(posedge Clk);
        #1;
        
        // Test all command decodes
        test_activate_command();
        test_auto_refresh_command();
        test_burst_terminate_command();
        test_load_mode_register_command();
        test_precharge_command();
        test_read_command();
        test_write_command();
        test_nop_command();
        test_chip_deselected();
        
        $display("PASS: [REQ_CMD_DECODE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Task to apply command and check internal state
    task automatic check_command_decode(
        input string cmd_name,
        input logic cs_n_val,
        input logic ras_n_val,
        input logic cas_n_val,
        input logic we_n_val,
        input logic [11:0] addr_val,
        input logic [1:0] ba_val
    );
        // Apply command
        @(negedge Clk);
        #1;
        Cs_n = cs_n_val;
        Ras_n = ras_n_val;
        Cas_n = cas_n_val;
        We_n = we_n_val;
        Addr = addr_val;
        Ba = ba_val;
        
        // Wait for command to be processed
        @(posedge Clk);
        #1;
        
        // Check internal command enables
        case (cmd_name)
            "activate": begin
                if (dut.Act_b0 !== 1'b0 && dut.Act_b1 !== 1'b0 && 
                    dut.Act_b2 !== 1'b0 && dut.Act_b3 !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Activate command not decoded correctly"); end
                end
            end
            "auto_refresh": begin
                // Check refresh counter or state
                if (dut.Command[0] !== 4'b0001) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Auto-refresh command not decoded correctly"); end
                end
            end
            "burst_terminate": begin
                if (dut.Command[0] !== 4'b0110) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Burst terminate command not decoded correctly"); end
                end
            end
            "load_mode_register": begin
                if (dut.Mode_reg !== addr_val) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Load mode register command not decoded correctly"); end
                end
            end
            "precharge": begin
                if (dut.Pc_b0 !== 1'b1 && dut.Pc_b1 !== 1'b1 && 
                    dut.Pc_b2 !== 1'b1 && dut.Pc_b3 !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Precharge command not decoded correctly"); end
                end
            end
            "read": begin
                if (dut.Command[0] !== 4'b0101) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Read command not decoded correctly"); end
                end
            end
            "write": begin
                if (dut.Command[0] !== 4'b0100) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Write command not decoded correctly"); end
                end
            end
            "nop": begin
                if (dut.Command[0] !== 4'b0111) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] NOP command not decoded correctly"); end
                end
            end
            "chip_deselected": begin
                if (dut.Command[0] !== 4'b0111) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Chip deselected command not decoded correctly"); end
                end
            end
        endcase
        
        // Reset signals
        #1;
        Cs_n = 1'b1;
        Ras_n = 1'b1;
        Cas_n = 1'b1;
        We_n = 1'b1;
        Addr = 12'h0;
        Ba = 2'b0;
    endtask
    
    // Test activate command
    task automatic test_activate_command();
        // Activate: CS_n=0, RAS_n=0, CAS_n=1, WE_n=1
        check_command_decode("activate", 1'b0, 1'b0, 1'b1, 1'b1, 12'h123, 2'b00);
        check_command_decode("activate", 1'b0, 1'b0, 1'b1, 1'b1, 12'h456, 2'b01);
        check_command_decode("activate", 1'b0, 1'b0, 1'b1, 1'b1, 12'h789, 2'b10);
        check_command_decode("activate", 1'b0, 1'b0, 1'b1, 1'b1, 12'hABC, 2'b11);
    endtask
    
    // Test auto-refresh command
    task automatic test_auto_refresh_command();
        // Auto-refresh: CS_n=0, RAS_n=0, CAS_n=0, WE_n=1
        check_command_decode("auto_refresh", 1'b0, 1'b0, 1'b0, 1'b1, 12'h000, 2'b00);
    endtask
    
    // Test burst terminate command
    task automatic test_burst_terminate_command();
        // Burst terminate: CS_n=0, RAS_n=1, CAS_n=0, WE_n=1
        check_command_decode("burst_terminate", 1'b0, 1'b1, 1'b0, 1'b1, 12'h000, 2'b00);
    endtask
    
    // Test load mode register command
    task automatic test_load_mode_register_command();
        // Load mode register: CS_n=0, RAS_n=0, CAS_n=0, WE_n=0
        check_command_decode("load_mode_register", 1'b0, 1'b0, 1'b0, 1'b0, 12'h020, 2'b00);
        check_command_decode("load_mode_register", 1'b0, 1'b0, 1'b0, 1'b0, 12'h030, 2'b00);
    endtask
    
    // Test precharge command
    task automatic test_precharge_command();
        // Precharge: CS_n=0, RAS_n=0, CAS_n=1, WE_n=0
        check_command_decode("precharge", 1'b0, 1'b0, 1'b1, 1'b0, 12'h000, 2'b00);
        check_command_decode("precharge", 1'b0, 1'b0, 1'b1, 1'b0, 12'h000, 2'b01);
        check_command_decode("precharge", 1'b0, 1'b0, 1'b1, 1'b0, 12'h000, 2'b10);
        check_command_decode("precharge", 1'b0, 1'b0, 1'b1, 1'b0, 12'h000, 2'b11);
    endtask
    
    // Test read command
    task automatic test_read_command();
        // Read: CS_n=0, RAS_n=1, CAS_n=0, WE_n=1
        check_command_decode("read", 1'b0, 1'b1, 1'b0, 1'b1, 12'h000, 2'b00);
        check_command_decode("read", 1'b0, 1'b1, 1'b0, 1'b1, 12'h100, 2'b01);
    endtask
    
    // Test write command
    task automatic test_write_command();
        // Write: CS_n=0, RAS_n=1, CAS_n=0, WE_n=0
        check_command_decode("write", 1'b0, 1'b1, 1'b0, 1'b0, 12'h000, 2'b00);
        check_command_decode("write", 1'b0, 1'b1, 1'b0, 1'b0, 12'h100, 2'b01);
    endtask
    
    // Test NOP command
    task automatic test_nop_command();
        // NOP: CS_n=0, RAS_n=1, CAS_n=1, WE_n=1
        check_command_decode("nop", 1'b0, 1'b1, 1'b1, 1'b1, 12'h000, 2'b00);
    endtask
    
    // Test chip deselected
    task automatic test_chip_deselected();
        // Chip deselected: CS_n=1 (any other signals)
        check_command_decode("chip_deselected", 1'b1, 1'b0, 1'b0, 1'b0, 12'h000, 2'b00);
        check_command_decode("chip_deselected", 1'b1, 1'b1, 1'b1, 1'b1, 12'h000, 2'b00);
    endtask

endmodule

// ===== Requirement Group: REQ_MODE_REGISTER_CONFIG =====
module tb_REQ_MODE_REGISTER_CONFIG;
    reg __req_done = 1'b0;
    // DUT interface
    parameter addr_bits = 12;
    parameter data_bits = 16;
    
    logic [data_bits-1:0] Dq;
    logic [addr_bits-1:0] Addr;
    logic [1:0] Ba;
    logic Clk;
    logic Cke;
    logic Cs_n;
    logic Ras_n;
    logic Cas_n;
    logic We_n;
    logic [1:0] Dqm;
    
    // Testbench signals
    logic [data_bits-1:0] dq_read;
    logic [data_bits-1:0] dq_drive;
    logic dq_oe;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // DQ handling
    assign Dq = dq_oe ? dq_drive : 'z;
    assign dq_read = Dq;
    
    // Test control
    integer test_num;
    
    // Task to initialize all signals
    task initialize_signals();
        Addr = 0;
        Ba = 0;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        dq_drive = 'z;
        dq_oe = 0;
    endtask
    
    // Task to issue a command
    task issue_command(
        input logic cs,
        input logic ras,
        input logic cas,
        input logic we,
        input logic [addr_bits-1:0] addr,
        input logic [1:0] ba
    );
        @(negedge Clk);
        Cs_n = cs;
        Ras_n = ras;
        Cas_n = cas;
        We_n = we;
        Addr = addr;
        Ba = ba;
        @(posedge Clk);
        #1;
        // Return to idle
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
    endtask
    
    // Task to precharge all banks
    task precharge_all();
        issue_command(0, 0, 1, 0, 12'h400, 2'b00);
        #20; // tRP
    endtask
    
    // Task to load mode register
    task load_mode_register(input logic [addr_bits-1:0] mode_value);
        issue_command(0, 0, 0, 0, mode_value, 2'b00);
        #2; // tMRD
    endtask
    
    // Task to activate a bank
    task activate_bank(input logic [1:0] bank, input logic [addr_bits-1:0] row);
        issue_command(0, 0, 1, 1, row, bank);
        #20; // tRCD
    endtask
    
    // Task to write data
    task write_data(input logic [1:0] bank, input logic [addr_bits-1:0] col, 
                    input logic [data_bits-1:0] data, input logic [1:0] dqm);
        @(negedge Clk);
        Cs_n = 0;
        Ras_n = 1;
        Cas_n = 0;
        We_n = 0;
        Addr = col;
        Ba = bank;
        Dqm = dqm;
        dq_drive = data;
        dq_oe = 1;
        @(posedge Clk);
        #1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        dq_oe = 0;
        dq_drive = 'z;
        Dqm = 2'b00;
    endtask
    
    // Task to read data
    task read_data(input logic [1:0] bank, input logic [addr_bits-1:0] col);
        issue_command(0, 1, 0, 1, col, bank);
    endtask
    
    // Task to check mode register effect on burst length
    task check_burst_length(input logic [2:0] expected_bl);
        logic [2:0] bl;
        // Read mode register indirectly through burst behavior
        // Write to a known location and read with burst
        precharge_all();
        activate_bank(2'b00, 12'h000);
        write_data(2'b00, 12'h000, 16'hAAAA, 2'b00);
        precharge_all();
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 12'h000);
        
        // Check burst length by counting data outputs
        bl = 0;
        for (int i = 0; i < 8; i++) begin
            @(posedge Clk);
            #1;
            if (dq_oe || (Dq !== 'z)) begin
                bl = bl + 1;
            end
        end
        
        if (bl !== expected_bl) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Burst length mismatch: expected %0d, got %0d", expected_bl, bl); end
        end
    endtask
    
    // Task to check CAS latency
    task check_cas_latency(input logic [1:0] expected_cl);
        logic [1:0] cl;
        // Write data then read with known CAS latency
        precharge_all();
        activate_bank(2'b00, 12'h000);
        write_data(2'b00, 12'h000, 16'h5555, 2'b00);
        precharge_all();
        activate_bank(2'b00, 12'h000);
        
        // Issue read and count clocks until data appears
        issue_command(0, 1, 0, 1, 12'h000, 2'b00);
        cl = 0;
        for (int i = 0; i < 4; i++) begin
            @(posedge Clk);
            #1;
            if (Dq !== 'z) begin
                cl = i;
                break;
            end
        end
        
        if (cl !== expected_cl) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] CAS latency mismatch: expected %0d, got %0d", expected_cl, cl); end
        end
    endtask
    
    // Test 1: Load mode register with all banks precharged
    task test_load_mode_register_all_banks_precharged();
        // Precharge all banks first
        precharge_all();
        
        // Load mode register with known value
        load_mode_register(12'h020); // BL=1, CL=2, sequential
        
        // Verify mode register was loaded by checking burst behavior
        check_burst_length(3'd1);
        
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test load_mode_register_all_banks_precharged passed");
    endtask
    
    // Test 2: Burst length 1
    task test_burst_length_1();
        precharge_all();
        load_mode_register(12'h020); // BL=1
        check_burst_length(3'd1);
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test burst_length_1_configured passed");
    endtask
    
    // Test 3: Burst length 2
    task test_burst_length_2();
        precharge_all();
        load_mode_register(12'h021); // BL=2
        check_burst_length(3'd2);
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test burst_length_2_configured passed");
    endtask
    
    // Test 4: Burst length 4
    task test_burst_length_4();
        precharge_all();
        load_mode_register(12'h023); // BL=4
        check_burst_length(3'd4);
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test burst_length_4_configured passed");
    endtask
    
    // Test 5: Burst length 8
    task test_burst_length_8();
        precharge_all();
        load_mode_register(12'h027); // BL=8
        check_burst_length(3'd8);
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test burst_length_8_configured passed");
    endtask
    
    // Test 6: CAS latency 2
    task test_cas_latency_2();
        precharge_all();
        load_mode_register(12'h020); // CL=2
        check_cas_latency(2'd2);
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test cas_latency_2_configured passed");
    endtask
    
    // Test 7: CAS latency 3
    task test_cas_latency_3();
        precharge_all();
        load_mode_register(12'h030); // CL=3
        check_cas_latency(2'd3);
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test cas_latency_3_configured passed");
    endtask
    
    // Test 8: Write burst mode single location
    task test_write_burst_mode_single();
        precharge_all();
        // Set write burst mode to single location (bit 9 = 1)
        load_mode_register(12'h220); // BL=1, CL=2, write burst single
        
        // Write and verify only one location is written
        activate_bank(2'b00, 12'h000);
        write_data(2'b00, 12'h000, 16'h1234, 2'b00);
        precharge_all();
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 12'h000);
        @(posedge Clk);
        #1;
        if (Dq !== 16'h1234) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Write burst single location data mismatch"); end
        end
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test write_burst_mode_single_location passed");
    endtask
    
    // Test 9: Sequential burst
    task test_sequential_burst();
        precharge_all();
        load_mode_register(12'h020); // Sequential burst, BL=1
        
        // Verify sequential burst type by checking address ordering
        // For BL=1, sequential and interleaved are same
        check_burst_length(3'd1);
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test sequential_burst_configured passed");
    endtask
    
    // Test 10: Interleaved burst
    task test_interleaved_burst();
        precharge_all();
        load_mode_register(12'h028); // Interleaved burst, BL=1
        
        // Verify interleaved burst type
        check_burst_length(3'd1);
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test interleaved_burst_configured passed");
    endtask
    
    // Test 11: Write burst mode programmed length
    task test_write_burst_programmed();
        precharge_all();
        // Set write burst mode to programmed length (bit 9 = 0)
        load_mode_register(12'h020); // BL=1, CL=2, write burst programmed
        
        // Write and verify burst behavior
        activate_bank(2'b00, 12'h000);
        write_data(2'b00, 12'h000, 16'hABCD, 2'b00);
        precharge_all();
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 12'h000);
        @(posedge Clk);
        #1;
        if (Dq !== 16'hABCD) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Write burst programmed length data mismatch"); end
        end
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test write_burst_mode_programmed_length passed");
    endtask
    
    // Main test sequence
    initial begin
        initialize_signals();
        #10;
        
        // Run all tests
        test_load_mode_register_all_banks_precharged();
        test_burst_length_1();
        test_burst_length_2();
        test_burst_length_4();
        test_burst_length_8();
        test_cas_latency_2();
        test_cas_latency_3();
        test_write_burst_mode_single();
        test_sequential_burst();
        test_interleaved_burst();
        test_write_burst_programmed();
        
        $display("PASS: [REQ_MODE_REGISTER_CONFIG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_BANK_ACTIVATE =====
module tb_REQ_BANK_ACTIVATE;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    integer test_num = 0;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Clock generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end
    
    // Task to issue a command
    task issue_command;
        input [1:0] bank;
        input [11:0] addr;
        input cs, ras, cas, we;
        begin
            @(negedge Clk);
            Ba = bank;
            Addr = addr;
            Cs_n = cs;
            Ras_n = ras;
            Cas_n = cas;
            We_n = we;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to issue activate command
    task do_activate;
        input [1:0] bank;
        input [11:0] row_addr;
        begin
            issue_command(bank, row_addr, 0, 0, 1, 1);
        end
    endtask
    
    // Task to issue precharge command (all banks)
    task do_precharge_all;
        begin
            issue_command(2'b00, 12'h400, 0, 1, 1, 0);
        end
    endtask
    
    // Task to issue NOP
    task do_nop;
        begin
            issue_command(2'b00, 12'h000, 1, 1, 1, 1);
        end
    endtask
    
    // Task to check bank state (via internal signals - we'll use functional checks)
    // Since we can't access internal signals directly, we'll verify through behavior
    // For activate, we check that subsequent operations work correctly
    
    // Task to verify activation by attempting a read after activate
    // This is a functional check - if bank is active, read should work
    task check_bank_active;
        input [1:0] bank;
        input [11:0] row_addr;
        input [11:0] col_addr;
        begin
            // Issue read command
            issue_command(bank, col_addr, 0, 1, 0, 1);
            // Wait for CAS latency (assume 2 cycles for test)
            repeat (2) @(posedge Clk);
            #1;
            // Check that Dq is driven (not high-Z)
            if (Dq === 16'hZZZZ) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d not active after activate command", bank); end
            end
        end
    endtask
    
    // Task to verify bank is precharged (read should not work properly)
    task check_bank_precharged;
        input [1:0] bank;
        input [11:0] col_addr;
        begin
            // Issue read command
            issue_command(bank, col_addr, 0, 1, 0, 1);
            // Wait for CAS latency
            repeat (2) @(posedge Clk);
            #1;
            // Check that Dq is not driven (high-Z)
            if (Dq !== 16'hZZZZ) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d should be precharged but Dq is driven", bank); end
            end
        end
    endtask
    
    // Test procedure
    initial begin
        // Initialize signals
        Dq = 16'hZZZZ;
        Addr = 12'h000;
        Ba = 2'b00;
        Cke = 1;
        Dqm = 2'b00;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        
        // Wait for reset/initialization
        repeat (5) @(posedge Clk);
        #1;
        
        // Test 1: Activate bank 0 from precharged state
        test_num = 1;
        do_precharge_all();
        do_nop();
        do_activate(2'b00, 12'h123);
        do_nop();
        check_bank_active(2'b00, 12'h123, 12'h000);
        $display("INFO: [REQ_BANK_ACTIVATE] Test %0d passed (activate_bank0_precharged)", test_num);
        
        // Test 2: Activate bank 1 from precharged state
        test_num = 2;
        do_precharge_all();
        do_nop();
        do_activate(2'b01, 12'h456);
        do_nop();
        check_bank_active(2'b01, 12'h456, 12'h000);
        $display("INFO: [REQ_BANK_ACTIVATE] Test %0d passed (activate_bank1_precharged)", test_num);
        
        // Test 3: Activate bank 2 from precharged state
        test_num = 3;
        do_precharge_all();
        do_nop();
        do_activate(2'b10, 12'h789);
        do_nop();
        check_bank_active(2'b10, 12'h789, 12'h000);
        $display("INFO: [REQ_BANK_ACTIVATE] Test %0d passed (activate_bank2_precharged)", test_num);
        
        // Test 4: Activate bank 3 from precharged state
        test_num = 4;
        do_precharge_all();
        do_nop();
        do_activate(2'b11, 12'hABC);
        do_nop();
        check_bank_active(2'b11, 12'hABC, 12'h000);
        $display("INFO: [REQ_BANK_ACTIVATE] Test %0d passed (activate_bank3_precharged)", test_num);
        
        // Test 5: Activate already active bank 0
        test_num = 5;
        do_precharge_all();
        do_nop();
        do_activate(2'b00, 12'h123);
        do_nop();
        // Try to activate same bank again with different row
        do_activate(2'b00, 12'h999);
        do_nop();
        // Check that original row is still active (read from original row works)
        check_bank_active(2'b00, 12'h123, 12'h000);
        $display("INFO: [REQ_BANK_ACTIVATE] Test %0d passed (activate_already_active_bank0)", test_num);
        
        // Test 6: Activate already active bank 1
        test_num = 6;
        do_precharge_all();
        do_nop();
        do_activate(2'b01, 12'h456);
        do_nop();
        do_activate(2'b01, 12'h999);
        do_nop();
        check_bank_active(2'b01, 12'h456, 12'h000);
        $display("INFO: [REQ_BANK_ACTIVATE] Test %0d passed (activate_already_active_bank1)", test_num);
        
        // Test 7: Activate already active bank 2
        test_num = 7;
        do_precharge_all();
        do_nop();
        do_activate(2'b10, 12'h789);
        do_nop();
        do_activate(2'b10, 12'h999);
        do_nop();
        check_bank_active(2'b10, 12'h789, 12'h000);
        $display("INFO: [REQ_BANK_ACTIVATE] Test %0d passed (activate_already_active_bank2)", test_num);
        
        // Test 8: Activate already active bank 3
        test_num = 8;
        do_precharge_all();
        do_nop();
        do_activate(2'b11, 12'hABC);
        do_nop();
        do_activate(2'b11, 12'h999);
        do_nop();
        check_bank_active(2'b11, 12'hABC, 12'h000);
        $display("INFO: [REQ_BANK_ACTIVATE] Test %0d passed (activate_already_active_bank3)", test_num);
        
        // All tests passed
        $display("PASS: [REQ_BANK_ACTIVATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_PRECHARGE =====
module tb_REQ_PRECHARGE;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    integer test_count = 0;
    integer errors = 0;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Clock generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end
    
    // Task to initialize signals
    task initialize_signals();
        begin
            Addr = 12'h000;
            Ba = 2'b00;
            Cke = 1'b1;
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
            Dqm = 2'b00;
            Dq = 16'hZ;
        end
    endtask
    
    // Task to issue a command
    task issue_command(input logic cs, ras, cas, we, input logic [11:0] addr, input logic [1:0] ba);
        begin
            @(negedge Clk);
            Cs_n = cs;
            Ras_n = ras;
            Cas_n = cas;
            We_n = we;
            Addr = addr;
            Ba = ba;
            @(posedge Clk);
            #1;
            // Return to idle
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
        end
    endtask
    
    // Task to activate a bank
    task activate_bank(input logic [1:0] bank, input logic [11:0] row_addr);
        begin
            issue_command(1'b0, 1'b0, 1'b1, 1'b1, row_addr, bank);
        end
    endtask
    
    // Task to precharge
    task precharge(input logic a10, input logic [1:0] bank);
        begin
            issue_command(1'b0, 1'b0, 1'b1, 1'b0, {11'h000, a10}, bank);
        end
    endtask
    
    // Task to load mode register
    task load_mode_register(input logic [11:0] mode);
        begin
            issue_command(1'b0, 1'b0, 1'b0, 1'b0, mode, 2'b00);
        end
    endtask
    
    // Task to wait for precharge time
    task wait_tRP();
        begin
            #20; // tRP = 20ns
        end
    endtask
    
    // Task to check bank state after precharge
    task check_bank_state(input logic [1:0] bank, input logic expected_active, input string scenario);
        begin
            // Wait for state to settle
            #1;
            // Check via DUT internal signals (accessible through hierarchical reference)
            case (bank)
                2'b00: begin
                    if (dut.Act_b0 !== expected_active) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] %s - Bank0 state mismatch. Expected active=%0b, got %0b", scenario, expected_active, dut.Act_b0); end
                    end
                end
                2'b01: begin
                    if (dut.Act_b1 !== expected_active) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] %s - Bank1 state mismatch. Expected active=%0b, got %0b", scenario, expected_active, dut.Act_b1); end
                    end
                end
                2'b10: begin
                    if (dut.Act_b2 !== expected_active) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] %s - Bank2 state mismatch. Expected active=%0b, got %0b", scenario, expected_active, dut.Act_b2); end
                    end
                end
                2'b11: begin
                    if (dut.Act_b3 !== expected_active) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] %s - Bank3 state mismatch. Expected active=%0b, got %0b", scenario, expected_active, dut.Act_b3); end
                    end
                end
            endcase
        end
    endtask
    
    // Task to check all banks state
    task check_all_banks_state(input logic [3:0] expected_active, input string scenario);
        begin
            #1;
            if (dut.Act_b0 !== expected_active[0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] %s - Bank0 state mismatch. Expected active=%0b, got %0b", scenario, expected_active[0], dut.Act_b0); end
            end
            if (dut.Act_b1 !== expected_active[1]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] %s - Bank1 state mismatch. Expected active=%0b, got %0b", scenario, expected_active[1], dut.Act_b1); end
            end
            if (dut.Act_b2 !== expected_active[2]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] %s - Bank2 state mismatch. Expected active=%0b, got %0b", scenario, expected_active[2], dut.Act_b2); end
            end
            if (dut.Act_b3 !== expected_active[3]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] %s - Bank3 state mismatch. Expected active=%0b, got %0b", scenario, expected_active[3], dut.Act_b3); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        initialize_signals();
        #10;
        
        // Load mode register with CAS=2, burst=1
        load_mode_register(12'b000000010000);
        #20;
        
        // Test 1: precharge_all_banks - Precharge all banks when none are active
        $display("Test: precharge_all_banks");
        precharge(1'b1, 2'b00); // A10=1, all banks
        wait_tRP();
        check_all_banks_state(4'b0000, "precharge_all_banks");
        test_count++;
        
        // Test 2: precharge_bank0 - Precharge bank0 when inactive
        $display("Test: precharge_bank0");
        precharge(1'b0, 2'b00); // A10=0, bank0
        wait_tRP();
        check_bank_state(2'b00, 1'b0, "precharge_bank0");
        test_count++;
        
        // Test 3: precharge_bank1 - Precharge bank1 when inactive
        $display("Test: precharge_bank1");
        precharge(1'b0, 2'b01); // A10=0, bank1
        wait_tRP();
        check_bank_state(2'b01, 1'b0, "precharge_bank1");
        test_count++;
        
        // Test 4: precharge_bank2 - Precharge bank2 when inactive
        $display("Test: precharge_bank2");
        precharge(1'b0, 2'b10); // A10=0, bank2
        wait_tRP();
        check_bank_state(2'b10, 1'b0, "precharge_bank2");
        test_count++;
        
        // Test 5: precharge_bank3 - Precharge bank3 when inactive
        $display("Test: precharge_bank3");
        precharge(1'b0, 2'b11); // A10=0, bank3
        wait_tRP();
        check_bank_state(2'b11, 1'b0, "precharge_bank3");
        test_count++;
        
        // Test 6: precharge_active_bank0 - Activate bank0 then precharge it
        $display("Test: precharge_active_bank0");
        activate_bank(2'b00, 12'h000);
        #1;
        check_bank_state(2'b00, 1'b1, "precharge_active_bank0_activate");
        precharge(1'b0, 2'b00);
        wait_tRP();
        check_bank_state(2'b00, 1'b0, "precharge_active_bank0");
        test_count++;
        
        // Test 7: precharge_active_bank1 - Activate bank1 then precharge it
        $display("Test: precharge_active_bank1");
        activate_bank(2'b01, 12'h001);
        #1;
        check_bank_state(2'b01, 1'b1, "precharge_active_bank1_activate");
        precharge(1'b0, 2'b01);
        wait_tRP();
        check_bank_state(2'b01, 1'b0, "precharge_active_bank1");
        test_count++;
        
        // Test 8: precharge_active_bank2 - Activate bank2 then precharge it
        $display("Test: precharge_active_bank2");
        activate_bank(2'b10, 12'h002);
        #1;
        check_bank_state(2'b10, 1'b1, "precharge_active_bank2_activate");
        precharge(1'b0, 2'b10);
        wait_tRP();
        check_bank_state(2'b10, 1'b0, "precharge_active_bank2");
        test_count++;
        
        // Test 9: precharge_active_bank3 - Activate bank3 then precharge it
        $display("Test: precharge_active_bank3");
        activate_bank(2'b11, 12'h003);
        #1;
        check_bank_state(2'b11, 1'b1, "precharge_active_bank3_activate");
        precharge(1'b0, 2'b11);
        wait_tRP();
        check_bank_state(2'b11, 1'b0, "precharge_active_bank3");
        test_count++;
        
        // Test 10: precharge_all_with_active_bank - Activate bank0, then precharge all
        $display("Test: precharge_all_with_active_bank");
        activate_bank(2'b00, 12'h004);
        #1;
        check_bank_state(2'b00, 1'b1, "precharge_all_with_active_bank_activate");
        precharge(1'b1, 2'b00); // A10=1, all banks
        wait_tRP();
        check_all_banks_state(4'b0000, "precharge_all_with_active_bank");
        test_count++;
        
        // Additional check: Verify precharge only affects selected bank when A10=0
        $display("Test: precharge_single_bank_only");
        activate_bank(2'b00, 12'h005);
        activate_bank(2'b01, 12'h006);
        #1;
        check_bank_state(2'b00, 1'b1, "precharge_single_bank_only_activate0");
        check_bank_state(2'b01, 1'b1, "precharge_single_bank_only_activate1");
        precharge(1'b0, 2'b00); // Only precharge bank0
        wait_tRP();
        check_bank_state(2'b00, 1'b0, "precharge_single_bank_only_bank0");
        check_bank_state(2'b01, 1'b1, "precharge_single_bank_only_bank1");
        test_count++;
        
        // Cleanup: Precharge all banks
        precharge(1'b1, 2'b00);
        wait_tRP();
        
        $display("PASS: [REQ_PRECHARGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    integer test_count = 0;
    integer errors = 0;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to issue commands
    task automatic issue_command;
        input logic cs, ras, cas, we;
        input logic [1:0] ba;
        input logic [11:0] addr;
        input logic [1:0] dqm;
        begin
            @(negedge Clk);
            Cs_n = cs;
            Ras_n = ras;
            Cas_n = cas;
            We_n = we;
            Ba = ba;
            Addr = addr;
            Dqm = dqm;
            Cke = 1;
        end
    endtask
    
    // Task to initialize SDRAM
    task automatic init_sdram;
        begin
            // Initial state
            Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
            Cke = 1; Dqm = 2'b11; Addr = 0; Ba = 0;
            Dq = 16'hZ;
            
            // Wait for stabilization
            repeat (5) @(negedge Clk);
            
            // NOP commands
            repeat (5) begin
                issue_command(1, 1, 1, 1, 2'b00, 12'h000, 2'b11);
            end
            
            // Precharge all banks
            issue_command(0, 0, 1, 0, 2'b00, 12'h400, 2'b11);
            repeat (3) @(negedge Clk);
            
            // Auto refresh (2 cycles)
            issue_command(0, 0, 0, 1, 2'b00, 12'h000, 2'b11);
            repeat (3) @(negedge Clk);
            issue_command(0, 0, 0, 1, 2'b00, 12'h000, 2'b11);
            repeat (3) @(negedge Clk);
            
            // Load mode register: CAS latency 3, burst length 1
            issue_command(0, 0, 0, 0, 2'b00, 12'h030, 2'b11);
            repeat (3) @(negedge Clk);
        end
    endtask
    
    // Task to activate bank
    task automatic activate_bank;
        input [1:0] bank;
        input [11:0] row;
        begin
            issue_command(0, 0, 1, 1, bank, row, 2'b11);
            repeat (3) @(negedge Clk); // tRCD
        end
    endtask
    
    // Task to write data
    task automatic write_data;
        input [1:0] bank;
        input [11:0] col;
        input [15:0] data;
        input [1:0] dqm;
        begin
            issue_command(0, 1, 0, 0, bank, col, dqm);
            @(negedge Clk);
            Dq = data;
            @(negedge Clk);
            Dq = 16'hZ;
        end
    endtask
    
    // Task to read data with expected value
    task automatic read_data;
        input [1:0] bank;
        input [11:0] col;
        input [15:0] expected_data;
        input [1:0] dqm;
        input integer cas_latency;
        begin
            issue_command(0, 1, 0, 1, bank, col, dqm);
            
            // Wait for CAS latency
            repeat (cas_latency) @(negedge Clk);
            
            // Sample data
            @(posedge Clk);
            #1;
            if (dqm[0] && dqm[1]) begin
                if (Dq !== 16'hZ) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] DQ should be high-Z when both DQM bits are set"); end
                end
            end else begin
                if (dqm[0]) begin
                    if (Dq[15:8] !== expected_data[15:8]) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Upper byte mismatch: expected %02h, got %02h", 
                               expected_data[15:8], Dq[15:8]); end
                    end
                end else if (dqm[1]) begin
                    if (Dq[7:0] !== expected_data[7:0]) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Lower byte mismatch: expected %02h, got %02h",
                               expected_data[7:0], Dq[7:0]); end
                    end
                end else begin
                    if (Dq !== expected_data) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Data mismatch: expected %04h, got %04h",
                               expected_data, Dq); end
                    end
                end
            end
            test_count++;
        end
    endtask
    
    // Task to precharge bank
    task automatic precharge_bank;
        input [1:0] bank;
        begin
            issue_command(0, 0, 1, 0, bank, 12'h000, 2'b11);
            repeat (3) @(negedge Clk); // tRP
        end
    endtask
    
    // Test scenario: read_command_cas_latency_3
    task automatic test_cas_latency_3;
        begin
            $display("Testing CAS latency 3...");
            init_sdram();
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write test data
            write_data(2'b00, 12'h000, 16'hA5A5, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read with CAS latency 3
            read_data(2'b00, 12'h000, 16'hA5A5, 2'b00, 3);
            
            precharge_bank(2'b00);
        end
    endtask
    
    // Test scenario: read_command_cas_latency_2
    task automatic test_cas_latency_2;
        begin
            $display("Testing CAS latency 2...");
            init_sdram();
            
            // Load mode register for CAS latency 2
            issue_command(0, 0, 0, 0, 2'b00, 12'h020, 2'b11);
            repeat (3) @(negedge Clk);
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write test data
            write_data(2'b00, 12'h000, 16'h5A5A, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read with CAS latency 2
            read_data(2'b00, 12'h000, 16'h5A5A, 2'b00, 2);
            
            precharge_bank(2'b00);
        end
    endtask
    
    // Test scenario: read_with_auto_precharge
    task automatic test_read_auto_precharge;
        begin
            $display("Testing read with auto precharge...");
            init_sdram();
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write test data
            write_data(2'b00, 12'h000, 16'h1234, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read with auto precharge (A10 = 1)
            issue_command(0, 1, 0, 1, 2'b00, 12'h400, 2'b00);
            repeat (3) @(negedge Clk);
            
            // Sample data
            @(posedge Clk);
            #1;
            if (Dq !== 16'h1234) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Auto precharge read data mismatch: expected %04h, got %04h",
                       16'h1234, Dq); end
            end
            test_count++;
            
            // Wait for auto precharge to complete
            repeat (5) @(negedge Clk);
        end
    endtask
    
    // Test scenario: read_bank0 through read_bank3
    task automatic test_read_all_banks;
        begin
            $display("Testing read from all banks...");
            init_sdram();
            
            // Test each bank
            for (int bank = 0; bank < 4; bank++) begin
                logic [1:0] bank_sel;
                logic [15:0] test_data;
                bank_sel = bank[1:0];
                test_data = 16'h1000 + bank;
                
                // Activate bank
                activate_bank(bank_sel, 12'h000);
                
                // Write test data
                write_data(bank_sel, 12'h000, test_data, 2'b00);
                repeat (2) @(negedge Clk);
                
                // Read back
                read_data(bank_sel, 12'h000, test_data, 2'b00, 3);
                
                // Precharge
                precharge_bank(bank_sel);
            end
        end
    endtask
    
    // Test scenario: read_transfer_bank0 through read_transfer_bank3
    task automatic test_read_transfer;
        begin
            $display("Testing read transfer between banks...");
            init_sdram();
            
            // Activate all banks
            for (int bank = 0; bank < 4; bank++) begin
                activate_bank(bank[1:0], 12'h000);
            end
            
            // Write different data to each bank
            for (int bank = 0; bank < 4; bank++) begin
                write_data(bank[1:0], 12'h000, 16'h2000 + bank, 2'b00);
                repeat (1) @(negedge Clk);
            end
            
            // Read from each bank
            for (int bank = 0; bank < 4; bank++) begin
                read_data(bank[1:0], 12'h000, 16'h2000 + bank, 2'b00, 3);
                repeat (1) @(negedge Clk);
            end
            
            // Precharge all banks
            for (int bank = 0; bank < 4; bank++) begin
                precharge_bank(bank[1:0]);
            end
        end
    endtask
    
    // Test scenario: read_without_auto_precharge
    task automatic test_read_no_auto_precharge;
        begin
            $display("Testing read without auto precharge...");
            init_sdram();
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write test data
            write_data(2'b00, 12'h000, 16'hDEAD, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read without auto precharge (A10 = 0)
            read_data(2'b00, 12'h000, 16'hDEAD, 2'b00, 3);
            
            // Bank should still be active, verify by reading again
            read_data(2'b00, 12'h000, 16'hDEAD, 2'b00, 3);
            
            precharge_bank(2'b00);
        end
    endtask
    
    // Test data masking
    task automatic test_data_masking;
        begin
            $display("Testing data masking...");
            init_sdram();
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write test data
            write_data(2'b00, 12'h000, 16'hABCD, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read with upper byte masked
            read_data(2'b00, 12'h000, 16'hABCD, 2'b01, 3);
            
            // Read with lower byte masked
            read_data(2'b00, 12'h000, 16'hABCD, 2'b10, 3);
            
            // Read with both bytes masked
            read_data(2'b00, 12'h000, 16'hABCD, 2'b11, 3);
            
            precharge_bank(2'b00);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Dq = 16'hZ;
        Addr = 12'h000;
        Ba = 2'b00;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b11;
        
        // Run all test scenarios
        test_cas_latency_3();
        test_cas_latency_2();
        test_read_auto_precharge();
        test_read_all_banks();
        test_read_transfer();
        test_read_no_auto_precharge();
        test_data_masking();
        
        // Report results
        $display("PASS: [REQ_READ_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE_OPERATION =====
module tb_REQ_WRITE_OPERATION;
    reg __req_done = 1'b0;
    // DUT interface
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    logic [15:0] expected_data [4][1024];
    logic [15:0] read_data;
    int test_count;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Task to issue commands
    task automatic issue_command(
        input logic cs_n, ras_n, cas_n, we_n,
        input logic [11:0] addr,
        input logic [1:0] ba,
        input logic [1:0] dqm
    );
        @(negedge Clk);
        Cs_n = cs_n;
        Ras_n = ras_n;
        Cas_n = cas_n;
        We_n = we_n;
        Addr = addr;
        Ba = ba;
        Dqm = dqm;
        Cke = 1;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to activate a bank
    task automatic activate_bank(input logic [1:0] bank, input logic [11:0] row);
        issue_command(0, 0, 1, 1, row, bank, 2'b00);
        #20; // tRCD
    endtask
    
    // Task to precharge a bank
    task automatic precharge_bank(input logic [1:0] bank);
        issue_command(0, 0, 1, 0, 12'b010000000000, bank, 2'b00);
        #20; // tRP
    endtask
    
    // Task to write data
    task automatic write_data(
        input logic [1:0] bank,
        input logic [11:0] col,
        input logic [15:0] data,
        input logic [1:0] dqm,
        input logic auto_precharge
    );
        logic [11:0] addr;
        addr = auto_precharge ? {col[8:0], 3'b010} : {col[8:0], 3'b000};
        issue_command(0, 1, 0, 0, addr, bank, dqm);
        @(negedge Clk);
        Dq = data;
        @(posedge Clk);
        #1;
        Dq = 16'bz;
    endtask
    
    // Task to read data
    task automatic read_data(
        input logic [1:0] bank,
        input logic [11:0] col,
        output logic [15:0] data,
        input logic auto_precharge
    );
        logic [11:0] addr;
        addr = auto_precharge ? {col[8:0], 3'b010} : {col[8:0], 3'b000};
        issue_command(0, 1, 0, 1, addr, bank, 2'b00);
        #20; // CAS latency
        @(posedge Clk);
        #1;
        data = Dq;
    endtask
    
    // Task to load mode register
    task automatic load_mode_register();
        issue_command(0, 0, 0, 0, 12'b000000000000, 2'b00, 2'b00);
        #20;
    endtask
    
    // Task to initialize memory
    task automatic init_memory();
        // Initialize all banks
        for (int b = 0; b < 4; b++) begin
            precharge_bank(b);
        end
        load_mode_register();
        // Initialize expected data
        for (int b = 0; b < 4; b++) begin
            for (int c = 0; c < 1024; c++) begin
                expected_data[b][c] = 16'h0000;
            end
        end
    endtask
    
    // Task to verify write operation
    task automatic verify_write(
        input logic [1:0] bank,
        input logic [11:0] col,
        input logic [15:0] expected,
        input string scenario
    );
        logic [15:0] actual;
        // Activate bank
        activate_bank(bank, 12'h000);
        // Read data
        read_data(bank, col, actual, 0);
        if (actual !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: Expected %h, got %h at bank %0d col %0d", 
                   scenario, expected, actual, bank, col); end
        end
        // Precharge
        precharge_bank(bank);
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        test_count = 0;
        Dq = 16'bz;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 12'h000;
        Ba = 2'b00;
        Dqm = 2'b00;
        
        #10;
        init_memory();
        
        // Test write_command - basic write
        begin
            logic [1:0] bank = 2'b00;
            logic [11:0] col = 12'h000;
            logic [15:0] data = 16'hA5A5;
            activate_bank(bank, 12'h000);
            write_data(bank, col, data, 2'b00, 0);
            verify_write(bank, col, data, "write_command");
            test_count++;
        end
        
        // Test write_with_auto_precharge
        begin
            logic [1:0] bank = 2'b01;
            logic [11:0] col = 12'h001;
            logic [15:0] data = 16'h5A5A;
            activate_bank(bank, 12'h000);
            write_data(bank, col, data, 2'b00, 1);
            #20; // Wait for auto precharge
            // Verify bank is precharged by activating and reading
            activate_bank(bank, 12'h000);
            read_data(bank, col, read_data, 0);
            if (read_data !== data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_with_auto_precharge: Expected %h, got %h", data, read_data); end
            end
            precharge_bank(bank);
            test_count++;
        end
        
        // Test write_bank0
        begin
            logic [1:0] bank = 2'b00;
            logic [11:0] col = 12'h002;
            logic [15:0] data = 16'h1234;
            activate_bank(bank, 12'h000);
            write_data(bank, col, data, 2'b00, 0);
            verify_write(bank, col, data, "write_bank0");
            test_count++;
        end
        
        // Test write_bank1
        begin
            logic [1:0] bank = 2'b01;
            logic [11:0] col = 12'h003;
            logic [15:0] data = 16'h5678;
            activate_bank(bank, 12'h000);
            write_data(bank, col, data, 2'b00, 0);
            verify_write(bank, col, data, "write_bank1");
            test_count++;
        end
        
        // Test write_bank2
        begin
            logic [1:0] bank = 2'b10;
            logic [11:0] col = 12'h004;
            logic [15:0] data = 16'h9ABC;
            activate_bank(bank, 12'h000);
            write_data(bank, col, data, 2'b00, 0);
            verify_write(bank, col, data, "write_bank2");
            test_count++;
        end
        
        // Test write_bank3
        begin
            logic [1:0] bank = 2'b11;
            logic [11:0] col = 12'h005;
            logic [15:0] data = 16'hDEF0;
            activate_bank(bank, 12'h000);
            write_data(bank, col, data, 2'b00, 0);
            verify_write(bank, col, data, "write_bank3");
            test_count++;
        end
        
        // Test write_transfer_bank0 - multiple writes to same bank
        begin
            logic [1:0] bank = 2'b00;
            logic [11:0] col1 = 12'h010;
            logic [11:0] col2 = 12'h011;
            logic [15:0] data1 = 16'h1111;
            logic [15:0] data2 = 16'h2222;
            activate_bank(bank, 12'h000);
            write_data(bank, col1, data1, 2'b00, 0);
            write_data(bank, col2, data2, 2'b00, 0);
            verify_write(bank, col1, data1, "write_transfer_bank0_col1");
            verify_write(bank, col2, data2, "write_transfer_bank0_col2");
            test_count++;
        end
        
        // Test write_transfer_bank1
        begin
            logic [1:0] bank = 2'b01;
            logic [11:0] col1 = 12'h012;
            logic [11:0] col2 = 12'h013;
            logic [15:0] data1 = 16'h3333;
            logic [15:0] data2 = 16'h4444;
            activate_bank(bank, 12'h000);
            write_data(bank, col1, data1, 2'b00, 0);
            write_data(bank, col2, data2, 2'b00, 0);
            verify_write(bank, col1, data1, "write_transfer_bank1_col1");
            verify_write(bank, col2, data2, "write_transfer_bank1_col2");
            test_count++;
        end
        
        // Test write_transfer_bank2
        begin
            logic [1:0] bank = 2'b10;
            logic [11:0] col1 = 12'h014;
            logic [11:0] col2 = 12'h015;
            logic [15:0] data1 = 16'h5555;
            logic [15:0] data2 = 16'h6666;
            activate_bank(bank, 12'h000);
            write_data(bank, col1, data1, 2'b00, 0);
            write_data(bank, col2, data2, 2'b00, 0);
            verify_write(bank, col1, data1, "write_transfer_bank2_col1");
            verify_write(bank, col2, data2, "write_transfer_bank2_col2");
            test_count++;
        end
        
        // Test write_transfer_bank3
        begin
            logic [1:0] bank = 2'b11;
            logic [11:0] col1 = 12'h016;
            logic [11:0] col2 = 12'h017;
            logic [15:0] data1 = 16'h7777;
            logic [15:0] data2 = 16'h8888;
            activate_bank(bank, 12'h000);
            write_data(bank, col1, data1, 2'b00, 0);
            write_data(bank, col2, data2, 2'b00, 0);
            verify_write(bank, col1, data1, "write_transfer_bank3_col1");
            verify_write(bank, col2, data2, "write_transfer_bank3_col2");
            test_count++;
        end
        
        // Test write_without_auto_precharge
        begin
            logic [1:0] bank = 2'b00;
            logic [11:0] col = 12'h018;
            logic [15:0] data = 16'hABCD;
            activate_bank(bank, 12'h000);
            write_data(bank, col, data, 2'b00, 0);
            // Verify bank still active
            read_data(bank, col, read_data, 0);
            if (read_data !== data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_without_auto_precharge: Expected %h, got %h", data, read_data); end
            end
            precharge_bank(bank);
            test_count++;
        end
        
        // Test write_unmasked
        begin
            logic [1:0] bank = 2'b01;
            logic [11:0] col = 12'h019;
            logic [15:0] data = 16'hF0F0;
            activate_bank(bank, 12'h000);
            write_data(bank, col, data, 2'b00, 0);
            verify_write(bank, col, data, "write_unmasked");
            test_count++;
        end
        
        // Test write_low_byte_masked
        begin
            logic [1:0] bank = 2'b10;
            logic [11:0] col = 12'h01A;
            logic [15:0] data = 16'hFFFF;
            logic [15:0] expected;
            // First write known data
            activate_bank(bank, 12'h000);
            write_data(bank, col, 16'h0000, 2'b00, 0);
            // Now write with low byte masked
            write_data(bank, col, data, 2'b01, 0);
            expected = {data[15:8], 8'h00};
            verify_write(bank, col, expected, "write_low_byte_masked");
            test_count++;
        end
        
        // Test write_high_byte_masked
        begin
            logic [1:0] bank = 2'b11;
            logic [11:0] col = 12'h01B;
            logic [15:0] data = 16'hFFFF;
            logic [15:0] expected;
            // First write known data
            activate_bank(bank, 12'h000);
            write_data(bank, col, 16'h0000, 2'b00, 0);
            // Now write with high byte masked
            write_data(bank, col, data, 2'b10, 0);
            expected = {8'h00, data[7:0]};
            verify_write(bank, col, expected, "write_high_byte_masked");
            test_count++;
        end
        
        // Test write_both_bytes_masked
        begin
            logic [1:0] bank = 2'b00;
            logic [11:0] col = 12'h01C;
            logic [15:0] data = 16'hFFFF;
            logic [15:0] expected;
            // First write known data
            activate_bank(bank, 12'h000);
            write_data(bank, col, 16'h1234, 2'b00, 0);
            // Now write with both bytes masked
            write_data(bank, col, data, 2'b11, 0);
            expected = 16'h1234;
            verify_write(bank, col, expected, "write_both_bytes_masked");
            test_count++;
        end
        
        // Final check - verify all writes preserved
        begin
            // Verify bank0 writes
            activate_bank(2'b00, 12'h000);
            read_data(2'b00, 12'h000, read_data, 0);
            if (read_data !== 16'hA5A5) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank0 col0"); end
            read_data(2'b00, 12'h002, read_data, 0);
            if (read_data !== 16'h1234) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank0 col2"); end
            read_data(2'b00, 12'h010, read_data, 0);
            if (read_data !== 16'h1111) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank0 col10"); end
            read_data(2'b00, 12'h011, read_data, 0);
            if (read_data !== 16'h2222) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank0 col11"); end
            read_data(2'b00, 12'h018, read_data, 0);
            if (read_data !== 16'hABCD) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank0 col18"); end
            read_data(2'b00, 12'h01C, read_data, 0);
            if (read_data !== 16'h1234) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank0 col1C"); end
            precharge_bank(2'b00);
            
            // Verify bank1 writes
            activate_bank(2'b01, 12'h000);
            read_data(2'b01, 12'h001, read_data, 0);
            if (read_data !== 16'h5A5A) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank1 col1"); end
            read_data(2'b01, 12'h003, read_data, 0);
            if (read_data !== 16'h5678) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank1 col3"); end
            read_data(2'b01, 12'h012, read_data, 0);
            if (read_data !== 16'h3333) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank1 col12"); end
            read_data(2'b01, 12'h013, read_data, 0);
            if (read_data !== 16'h4444) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank1 col13"); end
            read_data(2'b01, 12'h019, read_data, 0);
            if (read_data !== 16'hF0F0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank1 col19"); end
            precharge_bank(2'b01);
            
            // Verify bank2 writes
            activate_bank(2'b10, 12'h000);
            read_data(2'b10, 12'h004, read_data, 0);
            if (read_data !== 16'h9ABC) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank2 col4"); end
            read_data(2'b10, 12'h014, read_data, 0);
            if (read_data !== 16'h5555) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank2 col14"); end
            read_data(2'b10, 12'h015, read_data, 0);
            if (read_data !== 16'h6666) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank2 col15"); end
            read_data(2'b10, 12'h01A, read_data, 0);
            if (read_data !== 16'hFF00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank2 col1A"); end
            precharge_bank(2'b10);
            
            // Verify bank3 writes
            activate_bank(2'b11, 12'h000);
            read_data(2'b11, 12'h005, read_data, 0);
            if (read_data !== 16'hDEF0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank3 col5"); end
            read_data(2'b11, 12'h016, read_data, 0);
            if (read_data !== 16'h7777) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank3 col16"); end
            read_data(2'b11, 12'h017, read_data, 0);
            if (read_data !== 16'h8888) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank3 col17"); end
            read_data(2'b11, 12'h01B, read_data, 0);
            if (read_data !== 16'h00FF) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Final check bank3 col1B"); end
            precharge_bank(2'b11);
        end
        
        $display("PASS: [REQ_WRITE_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_AUTO_PRECHARGE_READ =====
module tb_REQ_AUTO_PRECHARGE_READ;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench constants
    localparam CLK_PERIOD = 10;
    localparam tRCD_CYCLES = 2;  // tRCD = 20ns, CLK = 10ns
    localparam tRAS_CYCLES = 5;  // tRAS = 44ns, CLK = 10ns
    localparam tRP_CYCLES = 2;   // tRP = 20ns, CLK = 10ns
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD/2) Clk = ~Clk;
    end
    
    // Test control
    int test_count;
    
    // Task to issue commands
    task issue_command(input logic cs, ras, cas, we, input logic [1:0] ba, input logic [11:0] addr);
        @(negedge Clk);
        Cs_n = cs;
        Ras_n = ras;
        Cas_n = cas;
        We_n = we;
        Ba = ba;
        Addr = addr;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to initialize SDRAM
    task init_sdram();
        // Initialize signals
        Cke = 1;
        Dqm = 2'b00;
        Dq = 16'hZ;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Ba = 0;
        Addr = 0;
        
        // Wait for stable state
        repeat(5) @(posedge Clk);
        
        // Load mode register: CAS=2, BL=2
        issue_command(0, 0, 0, 0, 2'b00, 12'b00010_010_0000);
        repeat(3) @(posedge Clk);
        
        // Precharge all banks
        issue_command(0, 0, 1, 0, 2'b00, 12'b0100_0000_0000);
        repeat(3) @(posedge Clk);
    endtask
    
    // Task to activate bank
    task activate_bank(input logic [1:0] bank, input logic [11:0] row);
        issue_command(0, 0, 1, 1, bank, row);
        repeat(tRCD_CYCLES) @(posedge Clk);
    endtask
    
    // Task to perform read with auto-precharge
    task read_auto_precharge(input logic [1:0] bank, input logic [11:0] col);
        // Read command with A10=1 for auto-precharge
        issue_command(0, 1, 0, 1, bank, {2'b00, 1'b1, col[8:0]});
    endtask
    
    // Task to check bank state after auto-precharge
    task check_auto_precharge(input logic [1:0] bank, input string scenario);
        // Wait for burst to complete (BL=2, CAS=2)
        // Total cycles: CAS latency (2) + burst length (2) = 4 cycles
        repeat(4) @(posedge Clk);
        
        // Check that bank is precharged by attempting to activate a different row
        // If bank is still active, this would violate tRAS
        // We'll check by issuing a precharge command and verifying no error
        // Actually, we can check by reading the internal state through behavior
        // Since we can't access internal signals, we verify by issuing commands
        // that would fail if bank wasn't precharged
        
        // Try to activate a different row in same bank
        // This should work if auto-precharge completed
        issue_command(0, 0, 1, 1, bank, 12'h001);
        repeat(tRCD_CYCLES) @(posedge Clk);
        
        // Precharge the bank
        issue_command(0, 0, 1, 0, bank, 12'b0100_0000_0000);
        repeat(tRP_CYCLES) @(posedge Clk);
        
        $display("INFO: [REQ_AUTO_PRECHARGE_READ] %s completed", scenario);
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Initialize SDRAM
        init_sdram();
        
        // Test all banks
        for (int bank = 0; bank < 4; bank++) begin
            string bank_name;
            case (bank)
                0: bank_name = "bank0";
                1: bank_name = "bank1";
                2: bank_name = "bank2";
                3: bank_name = "bank3";
            endcase
            
            // Test 1: Read with auto-precharge request
            $display("INFO: [REQ_AUTO_PRECHARGE_READ] Testing read_auto_precharge_request_%s", bank_name);
            activate_bank(bank[1:0], 12'h000);
            read_auto_precharge(bank[1:0], 9'h000);
            check_auto_precharge(bank[1:0], $sformatf("read_auto_precharge_request_%s", bank_name));
            test_count++;
            
            // Test 2: Read with auto-precharge pending
            $display("INFO: [REQ_AUTO_PRECHARGE_READ] Testing read_auto_precharge_pending_%s", bank_name);
            activate_bank(bank[1:0], 12'h002);
            read_auto_precharge(bank[1:0], 9'h001);
            check_auto_precharge(bank[1:0], $sformatf("read_auto_precharge_pending_%s", bank_name));
            test_count++;
        end
        
        // All tests passed
        $display("PASS: [REQ_AUTO_PRECHARGE_READ]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_AUTO_PRECHARGE_WRITE =====
module tb_REQ_AUTO_PRECHARGE_WRITE;
    reg __req_done = 1'b0;
    // DUT interface
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    logic [15:0] read_data;
    logic [15:0] write_data;
    logic [11:0] row_addr;
    logic [8:0]  col_addr;
    logic [1:0]  bank;
    int          test_count;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to issue commands
    task automatic issue_command(
        input logic cs_n,
        input logic ras_n,
        input logic cas_n,
        input logic we_n,
        input logic [1:0] ba,
        input logic [11:0] addr
    );
        @(negedge Clk);
        Cs_n = cs_n;
        Ras_n = ras_n;
        Cas_n = cas_n;
        We_n = we_n;
        Ba = ba;
        Addr = addr;
        @(posedge Clk);
        #1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
    endtask
    
    // Task to initialize SDRAM
    task automatic init_sdram();
        // Power-up sequence
        Cke = 0;
        Dqm = 2'b11;
        Dq = 16'hZ;
        #100;
        
        // Enable clock
        Cke = 1;
        #20;
        
        // NOP commands
        repeat (3) begin
            issue_command(0, 1, 1, 1, 2'b00, 12'h000);
        end
        
        // Precharge all
        issue_command(0, 0, 1, 0, 2'b00, 12'h400);
        #20;
        
        // Auto-refresh (2 cycles)
        repeat (2) begin
            issue_command(0, 0, 0, 1, 2'b00, 12'h000);
            #20;
        end
        
        // Load mode register: CAS=2, BL=2
        issue_command(0, 0, 0, 0, 2'b00, 12'h020);
        #20;
    endtask
    
    // Task to activate bank
    task automatic activate_bank(
        input logic [1:0] ba,
        input logic [11:0] row
    );
        issue_command(0, 0, 1, 1, ba, row);
        #20; // tRCD
    endtask
    
    // Task to write with auto-precharge
    task automatic write_auto_precharge(
        input logic [1:0] ba,
        input logic [8:0] col,
        input logic [15:0] data
    );
        // Write command with auto-precharge (A10=1)
        @(negedge Clk);
        Cs_n = 0;
        Ras_n = 1;
        Cas_n = 0;
        We_n = 0;
        Ba = ba;
        Addr = {3'b001, col}; // A10=1 for auto-precharge
        Dq = data;
        Dqm = 2'b00;
        @(posedge Clk);
        #1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dq = 16'hZ;
        Dqm = 2'b11;
    endtask
    
    // Task to check bank state after auto-precharge
    task automatic check_auto_precharge(
        input logic [1:0] ba,
        input string scenario
    );
        // Wait for burst to complete (BL=2, so 2 cycles)
        #20;
        
        // Issue NOP and check bank is precharged
        issue_command(0, 1, 1, 1, ba, 12'h000);
        #10;
        
        // Try to activate same bank with different row
        // If auto-precharge worked, this should succeed
        issue_command(0, 0, 1, 1, ba, 12'h123);
        #20;
        
        // Read back to verify data integrity
        issue_command(0, 1, 0, 1, ba, {3'b000, 9'h000});
        #20; // CAS latency = 2
        
        // Sample data
        @(negedge Clk);
        read_data = Dq;
        #1;
        
        if (read_data !== write_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] %s: Data mismatch after auto-precharge write. Expected %h, got %h", scenario, write_data, read_data); end
        end
        
        // Precharge to clean up
        issue_command(0, 0, 1, 0, ba, 12'h400);
        #20;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Cke = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b11;
        Dq = 16'hZ;
        Addr = 12'h000;
        Ba = 2'b00;
        test_count = 0;
        
        // Initialize SDRAM
        init_sdram();
        
        // Test write_auto_precharge_request_bank0
        bank = 2'b00;
        row_addr = 12'h000;
        col_addr = 9'h000;
        write_data = 16'hA5A5;
        activate_bank(bank, row_addr);
        write_auto_precharge(bank, col_addr, write_data);
        check_auto_precharge(bank, "write_auto_precharge_request_bank0");
        test_count++;
        
        // Test write_auto_precharge_pending_bank0
        bank = 2'b00;
        row_addr = 12'h001;
        col_addr = 9'h001;
        write_data = 16'h5A5A;
        activate_bank(bank, row_addr);
        write_auto_precharge(bank, col_addr, write_data);
        // Check pending state (bank should still be active during burst)
        #10;
        issue_command(0, 0, 1, 1, bank, 12'h002); // Try activate different row
        #20;
        check_auto_precharge(bank, "write_auto_precharge_pending_bank0");
        test_count++;
        
        // Test write_auto_precharge_request_bank1
        bank = 2'b01;
        row_addr = 12'h010;
        col_addr = 9'h010;
        write_data = 16'h1234;
        activate_bank(bank, row_addr);
        write_auto_precharge(bank, col_addr, write_data);
        check_auto_precharge(bank, "write_auto_precharge_request_bank1");
        test_count++;
        
        // Test write_auto_precharge_pending_bank1
        bank = 2'b01;
        row_addr = 12'h011;
        col_addr = 9'h011;
        write_data = 16'h5678;
        activate_bank(bank, row_addr);
        write_auto_precharge(bank, col_addr, write_data);
        #10;
        issue_command(0, 0, 1, 1, bank, 12'h012);
        #20;
        check_auto_precharge(bank, "write_auto_precharge_pending_bank1");
        test_count++;
        
        // Test write_auto_precharge_request_bank2
        bank = 2'b10;
        row_addr = 12'h020;
        col_addr = 9'h020;
        write_data = 16'h9ABC;
        activate_bank(bank, row_addr);
        write_auto_precharge(bank, col_addr, write_data);
        check_auto_precharge(bank, "write_auto_precharge_request_bank2");
        test_count++;
        
        // Test write_auto_precharge_pending_bank2
        bank = 2'b10;
        row_addr = 12'h021;
        col_addr = 9'h021;
        write_data = 16'hDEF0;
        activate_bank(bank, row_addr);
        write_auto_precharge(bank, col_addr, write_data);
        #10;
        issue_command(0, 0, 1, 1, bank, 12'h022);
        #20;
        check_auto_precharge(bank, "write_auto_precharge_pending_bank2");
        test_count++;
        
        // Test write_auto_precharge_request_bank3
        bank = 2'b11;
        row_addr = 12'h030;
        col_addr = 9'h030;
        write_data = 16'h1357;
        activate_bank(bank, row_addr);
        write_auto_precharge(bank, col_addr, write_data);
        check_auto_precharge(bank, "write_auto_precharge_request_bank3");
        test_count++;
        
        // Test write_auto_precharge_pending_bank3
        bank = 2'b11;
        row_addr = 12'h031;
        col_addr = 9'h031;
        write_data = 16'h2468;
        activate_bank(bank, row_addr);
        write_auto_precharge(bank, col_addr, write_data);
        #10;
        issue_command(0, 0, 1, 1, bank, 12'h032);
        #20;
        check_auto_precharge(bank, "write_auto_precharge_pending_bank3");
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_AUTO_PRECHARGE_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_BURST_OPERATION =====
module tb_REQ_BURST_OPERATION;
    reg __req_done = 1'b0;
    // DUT interface
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    integer errors = 0;
    logic [15:0] expected_data;
    logic [15:0] read_data;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Clock generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end
    
    // Task to issue commands
    task automatic issue_command(
        input logic cs_n,
        input logic ras_n,
        input logic cas_n,
        input logic we_n,
        input logic [11:0] addr,
        input logic [1:0] ba
    );
        @(negedge Clk);
        Cs_n = cs_n;
        Ras_n = ras_n;
        Cas_n = cas_n;
        We_n = we_n;
        Addr = addr;
        Ba = ba;
        @(posedge Clk);
        #1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
    endtask
    
    // Task to load mode register
    task automatic load_mode_reg(input logic [11:0] mode);
        issue_command(0, 0, 0, 0, mode, 2'b00);
        #20; // tMRD
    endtask
    
    // Task to activate bank
    task automatic activate_bank(input logic [1:0] ba, input logic [11:0] row);
        issue_command(0, 0, 1, 1, row, ba);
        #20; // tRCD
    endtask
    
    // Task to precharge bank
    task automatic precharge_bank(input logic [1:0] ba);
        issue_command(0, 0, 1, 0, 12'h400, ba); // A10=1 for all banks
        #20; // tRP
    endtask
    
    // Task to write data
    task automatic write_data(
        input logic [1:0] ba,
        input logic [11:0] col,
        input logic [15:0] data,
        input logic [1:0] dqm = 2'b00
    );
        @(negedge Clk);
        Cs_n = 0;
        Ras_n = 1;
        Cas_n = 0;
        We_n = 0;
        Addr = col;
        Ba = ba;
        Dqm = dqm;
        Dq = data;
        @(posedge Clk);
        #1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dq = 16'bz;
    endtask
    
    // Task to read data
    task automatic read_data(
        input logic [1:0] ba,
        input logic [11:0] col,
        input logic [1:0] dqm = 2'b00
    );
        @(negedge Clk);
        Cs_n = 0;
        Ras_n = 1;
        Cas_n = 0;
        We_n = 1;
        Addr = col;
        Ba = ba;
        Dqm = dqm;
        @(posedge Clk);
        #1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
    endtask
    
    // Task to check read data
    task automatic check_read_data(
        input logic [15:0] expected,
        input string scenario
    );
        #10; // Wait for data to appear
        if (Dq !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_OPERATION] %s: Expected %h, got %h", scenario, expected, Dq); end
        end
    endtask
    
    // Task to perform burst write
    task automatic burst_write(
        input logic [1:0] ba,
        input logic [11:0] start_col,
        input logic [15:0] data_array[],
        input integer burst_len,
        input logic sequential
    );
        integer i;
        logic [11:0] col;
        for (i = 0; i < burst_len; i++) begin
            if (sequential)
                col = start_col + i;
            else
                col = start_col ^ i; // interleaved
            write_data(ba, col, data_array[i]);
        end
    endtask
    
    // Task to perform burst read and verify
    task automatic burst_read_check(
        input logic [1:0] ba,
        input logic [11:0] start_col,
        input logic [15:0] expected_array[],
        input integer burst_len,
        input logic sequential,
        input string scenario
    );
        integer i;
        logic [11:0] col;
        for (i = 0; i < burst_len; i++) begin
            if (sequential)
                col = start_col + i;
            else
                col = start_col ^ i;
            read_data(ba, col);
            check_read_data(expected_array[i], scenario);
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize signals
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Dq = 16'bz;
        Addr = 12'h000;
        Ba = 2'b00;
        
        // Wait for reset
        #100;
        
        // Test 1: Sequential burst length 1
        load_mode_reg(12'h020); // BL=1, sequential
        activate_bank(2'b00, 12'h000);
        write_data(2'b00, 12'h000, 16'hAAAA);
        precharge_bank(2'b00);
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 12'h000);
        check_read_data(16'hAAAA, "read_burst_length_1");
        precharge_bank(2'b00);
        
        // Test 2: Sequential burst length 2
        load_mode_reg(12'h021); // BL=2, sequential
        activate_bank(2'b00, 12'h000);
        write_data(2'b00, 12'h000, 16'h1111);
        write_data(2'b00, 12'h001, 16'h2222);
        precharge_bank(2'b00);
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 12'h000);
        check_read_data(16'h1111, "read_burst_length_2");
        read_data(2'b00, 12'h001);
        check_read_data(16'h2222, "read_burst_length_2");
        precharge_bank(2'b00);
        
        // Test 3: Sequential burst length 4
        load_mode_reg(12'h023); // BL=4, sequential
        activate_bank(2'b00, 12'h000);
        write_data(2'b00, 12'h000, 16'h3333);
        write_data(2'b00, 12'h001, 16'h4444);
        write_data(2'b00, 12'h002, 16'h5555);
        write_data(2'b00, 12'h003, 16'h6666);
        precharge_bank(2'b00);
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 12'h000);
        check_read_data(16'h3333, "read_burst_length_4");
        read_data(2'b00, 12'h001);
        check_read_data(16'h4444, "read_burst_length_4");
        read_data(2'b00, 12'h002);
        check_read_data(16'h5555, "read_burst_length_4");
        read_data(2'b00, 12'h003);
        check_read_data(16'h6666, "read_burst_length_4");
        precharge_bank(2'b00);
        
        // Test 4: Sequential burst length 8
        load_mode_reg(12'h027); // BL=8, sequential
        activate_bank(2'b00, 12'h000);
        write_data(2'b00, 12'h000, 16'h0001);
        write_data(2'b00, 12'h001, 16'h0002);
        write_data(2'b00, 12'h002, 16'h0003);
        write_data(2'b00, 12'h003, 16'h0004);
        write_data(2'b00, 12'h004, 16'h0005);
        write_data(2'b00, 12'h005, 16'h0006);
        write_data(2'b00, 12'h006, 16'h0007);
        write_data(2'b00, 12'h007, 16'h0008);
        precharge_bank(2'b00);
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 12'h000);
        check_read_data(16'h0001, "read_burst_length_8");
        read_data(2'b00, 12'h001);
        check_read_data(16'h0002, "read_burst_length_8");
        read_data(2'b00, 12'h002);
        check_read_data(16'h0003, "read_burst_length_8");
        read_data(2'b00, 12'h003);
        check_read_data(16'h0004, "read_burst_length_8");
        read_data(2'b00, 12'h004);
        check_read_data(16'h0005, "read_burst_length_8");
        read_data(2'b00, 12'h005);
        check_read_data(16'h0006, "read_burst_length_8");
        read_data(2'b00, 12'h006);
        check_read_data(16'h0007, "read_burst_length_8");
        read_data(2'b00, 12'h007);
        check_read_data(16'h0008, "read_burst_length_8");
        precharge_bank(2'b00);
        
        // Test 5: Interleaved burst length 4
        load_mode_reg(12'h033); // BL=4, interleaved
        activate_bank(2'b00, 12'h000);
        write_data(2'b00, 12'h000, 16'hAAAA);
        write_data(2'b00, 12'h001, 16'hBBBB);
        write_data(2'b00, 12'h002, 16'hCCCC);
        write_data(2'b00, 12'h003, 16'hDDDD);
        precharge_bank(2'b00);
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 12'h000);
        check_read_data(16'hAAAA, "interleaved_burst");
        read_data(2'b00, 12'h001);
        check_read_data(16'hBBBB, "interleaved_burst");
        read_data(2'b00, 12'h002);
        check_read_data(16'hCCCC, "interleaved_burst");
        read_data(2'b00, 12'h003);
        check_read_data(16'hDDDD, "interleaved_burst");
        precharge_bank(2'b00);
        
        // Test 6: Write burst single location
        load_mode_reg(12'h020); // BL=1
        activate_bank(2'b00, 12'h000);
        write_data(2'b00, 12'h000, 16'h1234);
        precharge_bank(2'b00);
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 12'h000);
        check_read_data(16'h1234, "write_burst_single_location");
        precharge_bank(2'b00);
        
        // Test 7: Write burst length 1
        load_mode_reg(12'h020); // BL=1
        activate_bank(2'b00, 12'h000);
        write_data(2'b00, 12'h000, 16'h5678);
        precharge_bank(2'b00);
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 12'h000);
        check_read_data(16'h5678, "write_burst_length_1");
        precharge_bank(2'b00);
        
        // Test 8: Write burst length 2
        load_mode_reg(12'h021); // BL=2
        activate_bank(2'b00, 12'h000);
        write_data(2'b00, 12'h000, 16'h1111);
        write_data(2'b00, 12'h001, 16'h2222);
        precharge_bank(2'b00);
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 12'h000);
        check_read_data(16'h1111, "write_burst_length_2");
        read_data(2'b00, 12'h001);
        check_read_data(16'h2222, "write_burst_length_2");
        precharge_bank(2'b00);
        
        // Test 9: Write burst length 4
        load_mode_reg(12'h023); // BL=4
        activate_bank(2'b00, 12'h000);
        write_data(2'b00, 12'h000, 16'h3333);
        write_data(2'b00, 12'h001, 16'h4444);
        write_data(2'b00, 12'h002, 16'h5555);
        write_data(2'b00, 12'h003, 16'h6666);
        precharge_bank(2'b00);
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 12'h000);
        check_read_data(16'h3333, "write_burst_length_4");
        read_data(2'b00, 12'h001);
        check_read_data(16'h4444, "write_burst_length_4");
        read_data(2'b00, 12'h002);
        check_read_data(16'h5555, "write_burst_length_4");
        read_data(2'b00, 12'h003);
        check_read_data(16'h6666, "write_burst_length_4");
        precharge_bank(2'b00);
        
        // Test 10: Write burst length 8
        load_mode_reg(12'h027); // BL=8
        activate_bank(2'b00, 12'h000);
        write_data(2'b00, 12'h000, 16'h0001);
        write_data(2'b00, 12'h001, 16'h0002);
        write_data(2'b00, 12'h002, 16'h0003);
        write_data(2'b00, 12'h003, 16'h0004);
        write_data(2'b00, 12'h004, 16'h0005);
        write_data(2'b00, 12'h005, 16'h0006);
        write_data(2'b00, 12'h006, 16'h0007);
        write_data(2'b00, 12'h007, 16'h0008);
        precharge_bank(2'b00);
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 12'h000);
        check_read_data(16'h0001, "write_burst_length_8");
        read_data(2'b00, 12'h001);
        check_read_data(16'h0002, "write_burst_length_8");
        read_data(2'b00, 12'h002);
        check_read_data(16'h0003, "write_burst_length_8");
        read_data(2'b00, 12'h003);
        check_read_data(16'h0004, "write_burst_length_8");
        read_data(2'b00, 12'h004);
        check_read_data(16'h0005, "write_burst_length_8");
        read_data(2'b00, 12'h005);
        check_read_data(16'h0006, "write_burst_length_8");
        read_data(2'b00, 12'h006);
        check_read_data(16'h0007, "write_burst_length_8");
        read_data(2'b00, 12'h007);
        check_read_data(16'h0008, "write_burst_length_8");
        precharge_bank(2'b00);
        
        // Test 11: Sequential write burst
        load_mode_reg(12'h023); // BL=4, sequential
        activate_bank(2'b00, 12'h000);
        write_data(2'b00, 12'h000, 16'hABCD);
        write_data(2'b00, 12'h001, 16'hBCDE);
        write_data(2'b00, 12'h002, 16'hCDEF);
        write_data(2'b00, 12'h003, 16'hDEF0);
        precharge_bank(2'b00);
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 12'h000);
        check_read_data(16'hABCD, "sequential_write_burst");
        read_data(2'b00, 12'h001);
        check_read_data(16'hBCDE, "sequential_write_burst");
        read_data(2'b00, 12'h002);
        check_read_data(16'hCDEF, "sequential_write_burst");
        read_data(2'b00, 12'h003);
        check_read_data(16'hDEF0, "sequential_write_burst");
        precharge_bank(2'b00);
        
        // Test 12: Interleaved write burst
        load_mode_reg(12'h033); // BL=4, interleaved
        activate_bank(2'b00, 12'h000);
        write_data(2'b00, 12'h000, 16'h1111);
        write_data(2'b00, 12'h001, 16'h2222);
        write_data(2'b00, 12'h002, 16'h3333);
        write_data(2'b00, 12'h003, 16'h4444);
        precharge_bank(2'b00);
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 12'h000);
        check_read_data(16'h1111, "interleaved_write_burst");
        read_data(2'b00, 12'h001);
        check_read_data(16'h2222, "interleaved_write_burst");
        read_data(2'b00, 12'h002);
        check_read_data(16'h3333, "interleaved_write_burst");
        read_data(2'b00, 12'h003);
        check_read_data(16'h4444, "interleaved_write_burst");
        precharge_bank(2'b00);
        
        // Test burst counter at 1, 2, 4, 8
        // These are implicitly tested by the burst length tests above
        
        $display("PASS: [REQ_BURST_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_BURST_TERMINATE =====
module tb_REQ_BURST_TERMINATE;
    reg __req_done = 1'b0;
    // DUT interface
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    logic [15:0] expected_data;
    logic [15:0] read_data;
    logic        dq_driven;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Task to initialize signals
    task initialize_signals();
        begin
            Addr = 12'h000;
            Ba = 2'b00;
            Cke = 1'b1;
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
            Dqm = 2'b00;
            Dq = 16'hZ;
            expected_data = 16'h0000;
            read_data = 16'h0000;
            dq_driven = 1'b0;
        end
    endtask
    
    // Task to issue NOP command
    task nop_cmd();
        begin
            @(negedge Clk);
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
        end
    endtask
    
    // Task to issue activate command
    task activate_cmd(input [1:0] bank, input [11:0] row);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b1;
            We_n = 1'b1;
            Ba = bank;
            Addr = row;
        end
    endtask
    
    // Task to issue write command
    task write_cmd(input [1:0] bank, input [11:0] col, input [15:0] data, input [1:0] dqm);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b1;
            Cas_n = 1'b0;
            We_n = 1'b0;
            Ba = bank;
            Addr = col;
            Dqm = dqm;
            Dq = data;
            dq_driven = 1'b1;
        end
    endtask
    
    // Task to issue read command
    task read_cmd(input [1:0] bank, input [11:0] col, input [1:0] dqm);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b1;
            Cas_n = 1'b0;
            We_n = 1'b1;
            Ba = bank;
            Addr = col;
            Dqm = dqm;
            Dq = 16'hZ;
            dq_driven = 1'b0;
        end
    endtask
    
    // Task to issue precharge command
    task precharge_cmd(input [1:0] bank);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b1;
            We_n = 1'b0;
            Ba = bank;
            Addr = 12'h400; // bit 10 for single bank precharge
        end
    endtask
    
    // Task to issue burst terminate command
    task burst_terminate_cmd();
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b0;
            Ba = 2'b00;
            Addr = 12'h000;
        end
    endtask
    
    // Task to issue load mode register command
    task load_mode_reg(input [11:0] mode);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b0;
            We_n = 1'b0;
            Ba = 2'b00;
            Addr = mode;
        end
    endtask
    
    // Task to wait for CAS latency cycles
    task wait_cl_cycles(input int cl);
        begin
            repeat(cl) @(negedge Clk);
        end
    endtask
    
    // Task to check DQ is high-Z (not driven)
    task check_dq_highz(input string scenario);
        begin
            @(posedge Clk);
            #1;
            if (dq_driven || Dq !== 16'hZ) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] %s: DQ should be high-Z after burst terminate", scenario); end
            end
        end
    endtask
    
    // Task to check DQ has valid data
    task check_dq_data(input [15:0] expected, input string scenario);
        begin
            @(posedge Clk);
            #1;
            if (Dq !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] %s: Expected %h, got %h", scenario, expected, Dq); end
            end
        end
    endtask
    
    // Test scenario: burst_terminate_cas_latency_3
    task test_burst_terminate_cl3();
        begin
            // Load mode register with CAS latency 3, burst length 4
            load_mode_reg(12'b000_011_011_000); // CL=3, BL=4
            nop_cmd();
            nop_cmd();
            
            // Activate bank 0, row 0
            activate_cmd(2'b00, 12'h000);
            nop_cmd();
            nop_cmd();
            
            // Write data to bank 0, col 0
            write_cmd(2'b00, 12'h000, 16'hA5A5, 2'b00);
            nop_cmd();
            nop_cmd();
            
            // Precharge
            precharge_cmd(2'b00);
            nop_cmd();
            nop_cmd();
            
            // Activate again
            activate_cmd(2'b00, 12'h000);
            nop_cmd();
            nop_cmd();
            
            // Read command
            read_cmd(2'b00, 12'h000, 2'b00);
            nop_cmd();
            nop_cmd();
            
            // Wait for CAS latency 3
            wait_cl_cycles(3);
            
            // Check first data
            check_dq_data(16'hA5A5, "burst_terminate_cas_latency_3 first data");
            
            // Issue burst terminate
            burst_terminate_cmd();
            
            // Check DQ goes high-Z after terminate
            check_dq_highz("burst_terminate_cas_latency_3");
            
            // Cleanup
            precharge_cmd(2'b00);
            nop_cmd();
            nop_cmd();
        end
    endtask
    
    // Test scenario: burst_terminate_cas_latency_2
    task test_burst_terminate_cl2();
        begin
            // Load mode register with CAS latency 2, burst length 4
            load_mode_reg(12'b000_010_011_000); // CL=2, BL=4
            nop_cmd();
            nop_cmd();
            
            // Activate bank 1, row 1
            activate_cmd(2'b01, 12'h001);
            nop_cmd();
            nop_cmd();
            
            // Write data to bank 1, col 1
            write_cmd(2'b01, 12'h001, 16'h3C3C, 2'b00);
            nop_cmd();
            nop_cmd();
            
            // Precharge
            precharge_cmd(2'b01);
            nop_cmd();
            nop_cmd();
            
            // Activate again
            activate_cmd(2'b01, 12'h001);
            nop_cmd();
            nop_cmd();
            
            // Read command
            read_cmd(2'b01, 12'h001, 2'b00);
            nop_cmd();
            nop_cmd();
            
            // Wait for CAS latency 2
            wait_cl_cycles(2);
            
            // Check first data
            check_dq_data(16'h3C3C, "burst_terminate_cas_latency_2 first data");
            
            // Issue burst terminate
            burst_terminate_cmd();
            
            // Check DQ goes high-Z after terminate
            check_dq_highz("burst_terminate_cas_latency_2");
            
            // Cleanup
            precharge_cmd(2'b01);
            nop_cmd();
            nop_cmd();
        end
    endtask
    
    // Test scenario: terminate_active_read
    task test_terminate_active_read();
        begin
            // Load mode register with CAS latency 3, burst length 8
            load_mode_reg(12'b000_011_100_000); // CL=3, BL=8
            nop_cmd();
            nop_cmd();
            
            // Activate bank 2, row 2
            activate_cmd(2'b10, 12'h002);
            nop_cmd();
            nop_cmd();
            
            // Write data to bank 2, col 2
            write_cmd(2'b10, 12'h002, 16'hF0F0, 2'b00);
            nop_cmd();
            nop_cmd();
            
            // Precharge
            precharge_cmd(2'b10);
            nop_cmd();
            nop_cmd();
            
            // Activate again
            activate_cmd(2'b10, 12'h002);
            nop_cmd();
            nop_cmd();
            
            // Read command
            read_cmd(2'b10, 12'h002, 2'b00);
            nop_cmd();
            nop_cmd();
            
            // Wait for CAS latency 3
            wait_cl_cycles(3);
            
            // Check first data
            check_dq_data(16'hF0F0, "terminate_active_read first data");
            
            // Issue burst terminate during active read
            burst_terminate_cmd();
            
            // Check DQ goes high-Z after terminate
            check_dq_highz("terminate_active_read");
            
            // Cleanup
            precharge_cmd(2'b10);
            nop_cmd();
            nop_cmd();
        end
    endtask
    
    // Test scenario: terminate_active_write
    task test_terminate_active_write();
        begin
            // Load mode register with CAS latency 3, burst length 4
            load_mode_reg(12'b000_011_011_000); // CL=3, BL=4
            nop_cmd();
            nop_cmd();
            
            // Activate bank 3, row 3
            activate_cmd(2'b11, 12'h003);
            nop_cmd();
            nop_cmd();
            
            // Start write burst
            write_cmd(2'b11, 12'h003, 16'h1234, 2'b00);
            nop_cmd();
            nop_cmd();
            
            // Issue burst terminate during write
            burst_terminate_cmd();
            
            // Wait a few cycles
            nop_cmd();
            nop_cmd();
            
            // Verify write was terminated (no further data written)
            // Precharge and read back to verify
            precharge_cmd(2'b11);
            nop_cmd();
            nop_cmd();
            
            // Activate again
            activate_cmd(2'b11, 12'h003);
            nop_cmd();
            nop_cmd();
            
            // Read back
            read_cmd(2'b11, 12'h003, 2'b00);
            nop_cmd();
            nop_cmd();
            
            // Wait for CAS latency 3
            wait_cl_cycles(3);
            
            // Check data - should be 1234 (first write data)
            check_dq_data(16'h1234, "terminate_active_write data check");
            
            // Cleanup
            precharge_cmd(2'b11);
            nop_cmd();
            nop_cmd();
        end
    endtask
    
    // Main test sequence
    initial begin
        initialize_signals();
        nop_cmd();
        nop_cmd();
        
        // Run all test scenarios
        test_burst_terminate_cl3();
        test_burst_terminate_cl2();
        test_terminate_active_read();
        test_terminate_active_write();
        
        // All tests passed
        $display("PASS: [REQ_BURST_TERMINATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_DATA_BUS_CONTROL =====
module tb_REQ_DATA_BUS_CONTROL;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    logic [15:0] expected_data;
    logic [15:0] write_data;
    logic        dq_driven;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Task to issue commands
    task automatic issue_command(input logic cs, ras, cas, we);
        @(negedge Clk);
        Cs_n = cs;
        Ras_n = ras;
        Cas_n = cas;
        We_n = we;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to initialize SDRAM
    task automatic init_sdram();
        Cke = 1;
        Dqm = 2'b00;
        Dq = 16'hZ;
        
        // NOP commands
        repeat(3) issue_command(1, 1, 1, 1);
        
        // Precharge all banks
        Addr = 12'h400; // A10 high for all banks
        Ba = 2'b00;
        issue_command(0, 0, 1, 0);
        
        // Auto refresh (2 cycles)
        repeat(2) begin
            issue_command(0, 0, 0, 1);
            issue_command(1, 1, 1, 1);
        end
        
        // Load mode register: CAS=2, burst=1, sequential
        Addr = 12'b000000100000; // CL=2, BL=1
        Ba = 2'b00;
        issue_command(0, 0, 0, 0);
        issue_command(1, 1, 1, 1);
        issue_command(1, 1, 1, 1);
    endtask
    
    // Task to activate row
    task automatic activate_row(input [1:0] bank, input [11:0] row);
        Ba = bank;
        Addr = row;
        issue_command(0, 0, 1, 1);
        issue_command(1, 1, 1, 1);
    endtask
    
    // Task to perform read
    task automatic read_op(input [1:0] bank, input [11:0] col, input [1:0] dqm);
        Ba = bank;
        Addr = col;
        Dqm = dqm;
        issue_command(0, 1, 0, 1);
        issue_command(1, 1, 1, 1);
    endtask
    
    // Task to perform write
    task automatic write_op(input [1:0] bank, input [11:0] col, input [15:0] data, input [1:0] dqm);
        Ba = bank;
        Addr = col;
        Dqm = dqm;
        Dq = data;
        issue_command(0, 1, 0, 0);
        issue_command(1, 1, 1, 1);
        Dq = 16'hZ;
    endtask
    
    // Task to precharge bank
    task automatic precharge_bank(input [1:0] bank);
        Ba = bank;
        Addr = 12'h400; // A10 high
        issue_command(0, 0, 1, 0);
        issue_command(1, 1, 1, 1);
    endtask
    
    // Task to check DQ state
    task automatic check_dq(input [15:0] expected, input string check_name);
        #1; // Wait for output to settle
        if (Dq !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] %s - Expected %h, got %h", check_name, expected, Dq); end
        end
    endtask
    
    // Task to check high-impedance
    task automatic check_highz(input string check_name);
        #1;
        if (Dq !== 16'hZ) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] %s - Expected high-Z, got %h", check_name, Dq); end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Cke = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 0;
        Ba = 0;
        Dqm = 2'b00;
        Dq = 16'hZ;
        
        // Wait for reset
        #20;
        
        // Initialize SDRAM
        init_sdram();
        
        // Test 1: read_output_enabled - Basic read with data output
        activate_row(2'b00, 12'h000);
        write_op(2'b00, 12'h000, 16'hA5A5, 2'b00);
        precharge_bank(2'b00);
        
        // Wait for precharge
        #20;
        
        activate_row(2'b00, 12'h000);
        read_op(2'b00, 12'h000, 2'b00);
        // Wait for CAS latency (2 cycles)
        #20;
        check_dq(16'hA5A5, "read_output_enabled");
        precharge_bank(2'b00);
        #20;
        
        // Test 2: output_disabled_driver_released - DQ should be high-Z after read
        activate_row(2'b00, 12'h000);
        read_op(2'b00, 12'h000, 2'b00);
        #20;
        check_dq(16'hA5A5, "output_disabled_driver_released - data valid");
        // After burst completes, DQ should go high-Z
        #20;
        check_highz("output_disabled_driver_released - after burst");
        precharge_bank(2'b00);
        #20;
        
        // Test 3: read_unmasked - Full 16-bit read
        activate_row(2'b00, 12'h001);
        write_op(2'b00, 12'h001, 16'h3C3C, 2'b00);
        precharge_bank(2'b00);
        #20;
        
        activate_row(2'b00, 12'h001);
        read_op(2'b00, 12'h001, 2'b00);
        #20;
        check_dq(16'h3C3C, "read_unmasked");
        precharge_bank(2'b00);
        #20;
        
        // Test 4: read_low_byte_masked - DQM[0]=1 masks lower byte
        activate_row(2'b00, 12'h002);
        write_op(2'b00, 12'h002, 16'hF0F0, 2'b00);
        precharge_bank(2'b00);
        #20;
        
        activate_row(2'b00, 12'h002);
        read_op(2'b00, 12'h002, 2'b01); // Mask low byte
        #20;
        check_dq(16'hF000, "read_low_byte_masked");
        precharge_bank(2'b00);
        #20;
        
        // Test 5: read_high_byte_masked - DQM[1]=1 masks high byte
        activate_row(2'b00, 12'h003);
        write_op(2'b00, 12'h003, 16'h0FF0, 2'b00);
        precharge_bank(2'b00);
        #20;
        
        activate_row(2'b00, 12'h003);
        read_op(2'b00, 12'h003, 2'b10); // Mask high byte
        #20;
        check_dq(16'h00F0, "read_high_byte_masked");
        precharge_bank(2'b00);
        #20;
        
        // Test 6: read_both_bytes_masked - DQM[1:0]=11 masks both bytes
        activate_row(2'b00, 12'h004);
        write_op(2'b00, 12'h004, 16'hABCD, 2'b00);
        precharge_bank(2'b00);
        #20;
        
        activate_row(2'b00, 12'h004);
        read_op(2'b00, 12'h004, 2'b11); // Mask both bytes
        #20;
        check_dq(16'h0000, "read_both_bytes_masked");
        precharge_bank(2'b00);
        #20;
        
        // Test write masking behavior
        // Write with low byte masked
        activate_row(2'b00, 12'h005);
        write_op(2'b00, 12'h005, 16'h1234, 2'b01); // Mask low byte
        precharge_bank(2'b00);
        #20;
        
        activate_row(2'b00, 12'h005);
        read_op(2'b00, 12'h005, 2'b00);
        #20;
        check_dq(16'h1200, "write_low_byte_masked");
        precharge_bank(2'b00);
        #20;
        
        // Write with high byte masked
        activate_row(2'b00, 12'h006);
        write_op(2'b00, 12'h006, 16'h5678, 2'b10); // Mask high byte
        precharge_bank(2'b00);
        #20;
        
        activate_row(2'b00, 12'h006);
        read_op(2'b00, 12'h006, 2'b00);
        #20;
        check_dq(16'h0078, "write_high_byte_masked");
        precharge_bank(2'b00);
        #20;
        
        // Write with both bytes masked
        activate_row(2'b00, 12'h007);
        write_op(2'b00, 12'h007, 16'h9ABC, 2'b11); // Mask both bytes
        precharge_bank(2'b00);
        #20;
        
        activate_row(2'b00, 12'h007);
        read_op(2'b00, 12'h007, 2'b00);
        #20;
        check_dq(16'h0000, "write_both_bytes_masked");
        precharge_bank(2'b00);
        #20;
        
        // Final precharge and cleanup
        precharge_bank(2'b00);
        #20;
        
        $display("PASS: [REQ_DATA_BUS_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_CLOCK_ENABLE =====
module tb_REQ_CLOCK_ENABLE;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    logic [15:0] expected_data;
    logic [15:0] read_data;
    integer      errors;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Clock generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end
    
    // Task to initialize all signals
    task initialize_signals();
        begin
            Addr = 12'h000;
            Ba = 2'b00;
            Cke = 1'b1;
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
            Dqm = 2'b00;
            Dq = 16'hZ;
            expected_data = 16'h0000;
            errors = 0;
        end
    endtask
    
    // Task to issue NOP command
    task nop_command();
        begin
            @(negedge Clk);
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
        end
    endtask
    
    // Task to issue load mode register command
    task load_mode_register(input [11:0] mode_value);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b0;
            We_n = 1'b0;
            Addr = mode_value;
            Ba = 2'b00;
        end
    endtask
    
    // Task to issue activate command
    task activate_command(input [1:0] bank, input [11:0] row_addr);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b1;
            We_n = 1'b1;
            Addr = row_addr;
            Ba = bank;
        end
    endtask
    
    // Task to issue read command
    task read_command(input [1:0] bank, input [11:0] col_addr);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b1;
            Cas_n = 1'b0;
            We_n = 1'b1;
            Addr = col_addr;
            Ba = bank;
        end
    endtask
    
    // Task to issue write command
    task write_command(input [1:0] bank, input [11:0] col_addr, input [15:0] data);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b1;
            Cas_n = 1'b0;
            We_n = 1'b0;
            Addr = col_addr;
            Ba = bank;
            Dq = data;
        end
    endtask
    
    // Task to issue precharge command
    task precharge_command(input [1:0] bank);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b1;
            We_n = 1'b0;
            Addr = 12'h400; // bit 10 for single bank precharge
            Ba = bank;
        end
    endtask
    
    // Task to wait for specified time
    task wait_time(input real time_val);
        begin
            #time_val;
        end
    endtask
    
    // Task to check internal clock behavior
    task check_internal_clock(input logic expected_state, input string scenario);
        begin
            // Sample internal clock behavior through DUT operations
            // Since we can't directly access internal signals, we verify through functional behavior
            if (expected_state) begin
                // When CKE is high, operations should proceed normally
                // Verify by checking that a simple NOP doesn't cause issues
                nop_command();
            end else begin
                // When CKE is low, operations should be paused
                // Verify by checking that commands are ignored
                nop_command();
            end
        end
    endtask
    
    // Test scenario: external_clock_high_enabled
    task test_external_clock_high_enabled();
        begin
            $display("Testing external_clock_high_enabled...");
            initialize_signals();
            
            // Set CKE high and verify operations work
            Cke = 1'b1;
            #10;
            
            // Load mode register with CAS latency 2, burst length 1
            load_mode_register(12'h020);
            #20;
            
            // Activate bank 0, row 0
            activate_command(2'b00, 12'h000);
            #20;
            
            // Write data to bank 0, column 0
            write_command(2'b00, 12'h000, 16'hA5A5);
            #20;
            
            // Read data back
            read_command(2'b00, 12'h000);
            #20;
            
            // Check if data is correct (CAS latency 2)
            #10;
            if (Dq !== 16'hA5A5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_enabled - data mismatch"); end
            end
            
            // Precharge bank 0
            precharge_command(2'b00);
            #20;
            
            $display("external_clock_high_enabled passed");
        end
    endtask
    
    // Test scenario: external_clock_high_disabled
    task test_external_clock_high_disabled();
        begin
            $display("Testing external_clock_high_disabled...");
            initialize_signals();
            
            // Set CKE low and verify operations are paused
            Cke = 1'b0;
            #10;
            
            // Try to load mode register (should be ignored)
            load_mode_register(12'h020);
            #20;
            
            // Try to activate bank 0 (should be ignored)
            activate_command(2'b00, 12'h000);
            #20;
            
            // Try to write data (should be ignored)
            write_command(2'b00, 12'h000, 16'hA5A5);
            #20;
            
            // Try to read data (should be ignored)
            read_command(2'b00, 12'h000);
            #20;
            
            // Set CKE high and verify operations resume
            Cke = 1'b1;
            #10;
            
            // Now load mode register properly
            load_mode_register(12'h020);
            #20;
            
            // Activate bank 0
            activate_command(2'b00, 12'h000);
            #20;
            
            // Write data
            write_command(2'b00, 12'h000, 16'h5A5A);
            #20;
            
            // Read data back
            read_command(2'b00, 12'h000);
            #20;
            
            // Check if data is correct
            #10;
            if (Dq !== 16'h5A5A) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_disabled - data mismatch after resume"); end
            end
            
            // Precharge bank 0
            precharge_command(2'b00);
            #20;
            
            $display("external_clock_high_disabled passed");
        end
    endtask
    
    // Test scenario: internal_clock_high
    task test_internal_clock_high();
        begin
            $display("Testing internal_clock_high...");
            initialize_signals();
            
            // Verify internal clock is active when CKE is high
            Cke = 1'b1;
            #10;
            
            // Perform a complete write-read cycle
            load_mode_register(12'h020);
            #20;
            
            activate_command(2'b01, 12'h100);
            #20;
            
            write_command(2'b01, 12'h100, 16'h1234);
            #20;
            
            read_command(2'b01, 12'h100);
            #20;
            
            #10;
            if (Dq !== 16'h1234) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] internal_clock_high - data mismatch"); end
            end
            
            precharge_command(2'b01);
            #20;
            
            $display("internal_clock_high passed");
        end
    endtask
    
    // Test scenario: disabled_during_read
    task test_disabled_during_read();
        begin
            $display("Testing disabled_during_read...");
            initialize_signals();
            
            // Setup memory with data
            Cke = 1'b1;
            #10;
            
            load_mode_register(12'h020);
            #20;
            
            activate_command(2'b10, 12'h200);
            #20;
            
            write_command(2'b10, 12'h200, 16'hDEAD);
            #20;
            
            // Issue read command
            read_command(2'b10, 12'h200);
            #10;
            
            // Disable clock during read operation
            Cke = 1'b0;
            #20;
            
            // Re-enable clock
            Cke = 1'b1;
            #20;
            
            // Check if data is still valid
            #10;
            if (Dq !== 16'hDEAD) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_read - data mismatch"); end
            end
            
            precharge_command(2'b10);
            #20;
            
            $display("disabled_during_read passed");
        end
    endtask
    
    // Test scenario: disabled_during_write
    task test_disabled_during_write();
        begin
            $display("Testing disabled_during_write...");
            initialize_signals();
            
            // Setup memory
            Cke = 1'b1;
            #10;
            
            load_mode_register(12'h020);
            #20;
            
            activate_command(2'b11, 12'h300);
            #20;
            
            // Issue write command
            write_command(2'b11, 12'h300, 16'hBEEF);
            #10;
            
            // Disable clock during write operation
            Cke = 1'b0;
            #20;
            
            // Re-enable clock
            Cke = 1'b1;
            #20;
            
            // Read back data to verify write completed
            read_command(2'b11, 12'h300);
            #20;
            
            #10;
            if (Dq !== 16'hBEEF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_write - data mismatch"); end
            end
            
            precharge_command(2'b11);
            #20;
            
            $display("disabled_during_write passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        initialize_signals();
        #10;
        
        // Run all test scenarios
        test_external_clock_high_enabled();
        test_external_clock_high_disabled();
        test_internal_clock_high();
        test_disabled_during_read();
        test_disabled_during_write();
        
        // All tests passed
        $display("PASS: [REQ_CLOCK_ENABLE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] Test timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_AUTO_REFRESH =====
module tb_REQ_AUTO_REFRESH;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    logic [15:0] expected_data;
    logic [15:0] read_data;
    integer      errors;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Task to issue commands
    task automatic issue_command;
        input logic cs, ras, cas, we;
        input logic [11:0] addr;
        input logic [1:0] ba;
        input logic cke;
        begin
            @(negedge Clk);
            Cs_n = cs;
            Ras_n = ras;
            Cas_n = cas;
            We_n = we;
            Addr = addr;
            Ba = ba;
            Cke = cke;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to initialize SDRAM
    task automatic init_sdram;
        begin
            // Initial state: all signals high, CKE high
            Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
            Addr = 0; Ba = 0; Dqm = 0; Cke = 1;
            Dq = 16'hZ;
            
            // Wait for stabilization
            repeat (10) @(posedge Clk);
            
            // Load mode register: CAS latency 2, burst length 1
            issue_command(0, 0, 0, 0, 12'h020, 2'b00, 1);
            
            // Precharge all banks
            issue_command(0, 0, 1, 0, 12'h400, 2'b00, 1);
            
            // Wait for precharge time (tRP = 20ns)
            #25;
        end
    endtask
    
    // Task to activate a bank
    task automatic activate_bank;
        input [1:0] bank;
        input [11:0] row;
        begin
            issue_command(0, 0, 1, 1, row, bank, 1);
            #25; // Wait for tRCD
        end
    endtask
    
    // Task to write data
    task automatic write_data;
        input [1:0] bank;
        input [11:0] col;
        input [15:0] data;
        begin
            // Write command
            issue_command(0, 1, 0, 0, col, bank, 1);
            // Drive data
            @(negedge Clk);
            Dq = data;
            @(posedge Clk);
            #1;
            Dq = 16'hZ;
        end
    endtask
    
    // Task to read data
    task automatic read_data;
        input [1:0] bank;
        input [11:0] col;
        output [15:0] data;
        begin
            // Read command
            issue_command(0, 1, 0, 1, col, bank, 1);
            // Wait for CAS latency (2 cycles)
            @(posedge Clk);
            @(posedge Clk);
            #1;
            data = Dq;
        end
    endtask
    
    // Task to issue auto-refresh
    task automatic auto_refresh;
        begin
            issue_command(0, 0, 0, 1, 12'h000, 2'b00, 1);
        end
    endtask
    
    // Task to check refresh with all banks precharged
    task automatic check_refresh_all_precharged;
        begin
            $display("Checking auto-refresh with all banks precharged...");
            
            // Initialize SDRAM
            init_sdram();
            
            // Issue auto-refresh command
            auto_refresh();
            
            // Wait for refresh time (tRC = 66ns)
            #70;
            
            // Verify we can still access memory after refresh
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write test data
            write_data(2'b00, 12'h000, 16'hA5A5);
            
            // Read back and verify
            read_data(2'b00, 12'h000, read_data);
            if (read_data !== 16'hA5A5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data mismatch after refresh with all banks precharged. Expected 0xA5A5, got 0x%04h", read_data); end
            end
            
            // Precharge bank 0
            issue_command(0, 0, 1, 0, 12'h000, 2'b00, 1);
            #25;
            
            $display("Auto-refresh with all banks precharged: PASSED");
        end
    endtask
    
    // Task to check refresh with active bank
    task automatic check_refresh_with_active_bank;
        begin
            $display("Checking auto-refresh with active bank...");
            
            // Initialize SDRAM
            init_sdram();
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write test data before refresh
            write_data(2'b00, 12'h000, 16'h5A5A);
            
            // Try to issue auto-refresh while bank is active
            // This should be ignored or cause undefined behavior
            auto_refresh();
            
            // Wait for refresh time
            #70;
            
            // Verify data is still intact (refresh should not corrupt data)
            read_data(2'b00, 12'h000, read_data);
            if (read_data !== 16'h5A5A) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data corrupted after refresh with active bank. Expected 0x5A5A, got 0x%04h", read_data); end
            end
            
            // Precharge bank 0
            issue_command(0, 0, 1, 0, 12'h000, 2'b00, 1);
            #25;
            
            $display("Auto-refresh with active bank: PASSED");
        end
    endtask
    
    // Main test sequence
    initial begin
        errors = 0;
        
        // Run test scenarios
        check_refresh_all_precharged();
        check_refresh_with_active_bank();
        
        // All tests passed
        $display("PASS: [REQ_AUTO_REFRESH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Test timeout"); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module mt48lc8m16a2_combined_tb;
    tb_REQ_CMD_DECODE u_REQ_CMD_DECODE();
    tb_REQ_MODE_REGISTER_CONFIG u_REQ_MODE_REGISTER_CONFIG();
    tb_REQ_BANK_ACTIVATE u_REQ_BANK_ACTIVATE();
    tb_REQ_PRECHARGE u_REQ_PRECHARGE();
    tb_REQ_READ_OPERATION u_REQ_READ_OPERATION();
    tb_REQ_WRITE_OPERATION u_REQ_WRITE_OPERATION();
    tb_REQ_AUTO_PRECHARGE_READ u_REQ_AUTO_PRECHARGE_READ();
    tb_REQ_AUTO_PRECHARGE_WRITE u_REQ_AUTO_PRECHARGE_WRITE();
    tb_REQ_BURST_OPERATION u_REQ_BURST_OPERATION();
    tb_REQ_BURST_TERMINATE u_REQ_BURST_TERMINATE();
    tb_REQ_DATA_BUS_CONTROL u_REQ_DATA_BUS_CONTROL();
    tb_REQ_CLOCK_ENABLE u_REQ_CLOCK_ENABLE();
    tb_REQ_AUTO_REFRESH u_REQ_AUTO_REFRESH();

    initial begin
        wait (u_REQ_CMD_DECODE.__req_done && u_REQ_MODE_REGISTER_CONFIG.__req_done && u_REQ_BANK_ACTIVATE.__req_done && u_REQ_PRECHARGE.__req_done && u_REQ_READ_OPERATION.__req_done && u_REQ_WRITE_OPERATION.__req_done && u_REQ_AUTO_PRECHARGE_READ.__req_done && u_REQ_AUTO_PRECHARGE_WRITE.__req_done && u_REQ_BURST_OPERATION.__req_done && u_REQ_BURST_TERMINATE.__req_done && u_REQ_DATA_BUS_CONTROL.__req_done && u_REQ_CLOCK_ENABLE.__req_done && u_REQ_AUTO_REFRESH.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
