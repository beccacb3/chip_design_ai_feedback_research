`timescale 1ns/1ps

module tb_REQ_PRECHARGE;
    // DUT interface signals
    wire [15:0] Dq;
    logic [15:0] dq_drive;
    logic dq_drive_en;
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
    
    // Bidirectional data bus control
    assign Dq = dq_drive_en ? dq_drive : 16'hZ;
    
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
            dq_drive = 16'hZ;
            dq_drive_en = 1'b0;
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
                        $fatal(1, "FAIL: [REQ_PRECHARGE] %s - Bank0 state mismatch. Expected active=%0b, got %0b", scenario, expected_active, dut.Act_b0);
                    end
                end
                2'b01: begin
                    if (dut.Act_b1 !== expected_active) begin
                        $fatal(1, "FAIL: [REQ_PRECHARGE] %s - Bank1 state mismatch. Expected active=%0b, got %0b", scenario, expected_active, dut.Act_b1);
                    end
                end
                2'b10: begin
                    if (dut.Act_b2 !== expected_active) begin
                        $fatal(1, "FAIL: [REQ_PRECHARGE] %s - Bank2 state mismatch. Expected active=%0b, got %0b", scenario, expected_active, dut.Act_b2);
                    end
                end
                2'b11: begin
                    if (dut.Act_b3 !== expected_active) begin
                        $fatal(1, "FAIL: [REQ_PRECHARGE] %s - Bank3 state mismatch. Expected active=%0b, got %0b", scenario, expected_active, dut.Act_b3);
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
                $fatal(1, "FAIL: [REQ_PRECHARGE] %s - Bank0 state mismatch. Expected active=%0b, got %0b", scenario, expected_active[0], dut.Act_b0);
            end
            if (dut.Act_b1 !== expected_active[1]) begin
                $fatal(1, "FAIL: [REQ_PRECHARGE] %s - Bank1 state mismatch. Expected active=%0b, got %0b", scenario, expected_active[1], dut.Act_b1);
            end
            if (dut.Act_b2 !== expected_active[2]) begin
                $fatal(1, "FAIL: [REQ_PRECHARGE] %s - Bank2 state mismatch. Expected active=%0b, got %0b", scenario, expected_active[2], dut.Act_b2);
            end
            if (dut.Act_b3 !== expected_active[3]) begin
                $fatal(1, "FAIL: [REQ_PRECHARGE] %s - Bank3 state mismatch. Expected active=%0b, got %0b", scenario, expected_active[3], dut.Act_b3);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_PRECHARGE] Testbench timeout");
    end

endmodule
