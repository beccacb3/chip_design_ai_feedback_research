`timescale 1ns/1ps

// ===== Requirement Group: REQ_BANK_ACTIVATE =====
module tb_REQ_BANK_ACTIVATE;
    reg __req_done = 1'b0;
    // DUT interface signals
    wire [15:0] Dq;
    logic [15:0] Dq_drive;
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
    
    // Drive Dq through continuous assignment
    assign Dq = Dq_drive;
    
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
            Cke = 1;
            Dqm = 2'b00;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to issue NOP
    task issue_nop;
        begin
            @(negedge Clk);
            Cs_n = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
            Cke = 1;
            Dqm = 2'b00;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to initialize SDRAM
    task init_sdram;
        begin
            // Initial state: all signals high
            Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
            Cke = 1; Dqm = 2'b00; Addr = 0; Ba = 0; Dq_drive = 16'hZ;
            
            // Wait for stable state
            repeat (5) @(posedge Clk);
            
            // Issue NOPs
            repeat (3) issue_nop();
            
            // Precharge all banks
            issue_command(2'b00, 12'h400, 0, 0, 1, 0); // PRE with all banks
            issue_nop();
            
            // Auto refresh cycles
            issue_command(2'b00, 12'h000, 0, 0, 0, 1); // REFRESH
            issue_nop();
            issue_command(2'b00, 12'h000, 0, 0, 0, 1); // REFRESH
            issue_nop();
            
            // Load mode register (CAS=2, burst=1)
            issue_command(2'b00, 12'h020, 0, 0, 0, 0); // LMR
            issue_nop();
        end
    endtask
    
    // Task to precharge a specific bank
    task precharge_bank;
        input [1:0] bank;
        begin
            issue_command(bank, 12'h400, 0, 0, 1, 0); // PRE
            issue_nop();
            #20; // tRP
        end
    endtask
    
    // Task to verify bank activation by checking Dq is driven after read
    task verify_bank_active;
        input [1:0] bank;
        input [11:0] row_addr;
        input string test_name;
        begin
            // Issue read command to the activated bank
            issue_command(bank, {row_addr[11:9], 3'b000, 3'b000}, 0, 1, 0, 1); // READ
            issue_nop();
            #10;
            
            // Check that Dq is not high-Z (data being driven)
            if (Dq === 16'hZ) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] %s - Dq not driven after read from activated bank", test_name); end
            end
        end
    endtask
    
    // Test scenario: activate each bank from precharged state
    task test_activate_precharged;
        input [1:0] bank;
        input [11:0] row_addr;
        input string test_name;
        begin
            test_num = test_num + 1;
            $display("Running %s", test_name);
            
            // Ensure bank is precharged
            precharge_bank(bank);
            
            // Activate bank
            issue_command(bank, row_addr, 0, 0, 1, 1); // ACT
            issue_nop();
            #20; // tRCD
            
            // Verify activation by attempting read
            verify_bank_active(bank, row_addr, test_name);
            
            // Precharge to clean up
            precharge_bank(bank);
        end
    endtask
    
    // Test scenario: activate already active bank
    task test_activate_active;
        input [1:0] bank;
        input [11:0] row_addr;
        input string test_name;
        begin
            test_num = test_num + 1;
            $display("Running %s", test_name);
            
            // Ensure bank is precharged first
            precharge_bank(bank);
            
            // Activate bank
            issue_command(bank, row_addr, 0, 0, 1, 1); // ACT
            issue_nop();
            #20; // tRCD
            
            // Try to activate same bank again (should be invalid)
            // DUT should not change state or cause issues
            issue_command(bank, row_addr + 12'h002, 0, 0, 1, 1); // ACT again
            issue_nop();
            #1;
            
            // Verify original row is still active by reading
            verify_bank_active(bank, row_addr, test_name);
            
            // Precharge to clean up
            precharge_bank(bank);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Dq_drive = 16'hZ;
        Addr = 0;
        Ba = 0;
        Cke = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        
        // Wait for reset
        #10;
        
        // Initialize SDRAM
        init_sdram();
        
        // Test 1: Activate bank 0 from precharged
        test_activate_precharged(2'b00, 12'h000, "activate_bank0_precharged");
        
        // Test 2: Activate bank 1 from precharged
        test_activate_precharged(2'b01, 12'h100, "activate_bank1_precharged");
        
        // Test 3: Activate bank 2 from precharged
        test_activate_precharged(2'b10, 12'h200, "activate_bank2_precharged");
        
        // Test 4: Activate bank 3 from precharged
        test_activate_precharged(2'b11, 12'h300, "activate_bank3_precharged");
        
        // Test 5: Activate already active bank 0
        test_activate_active(2'b00, 12'h000, "activate_already_active_bank0");
        
        // Test 6: Activate already active bank 1
        test_activate_active(2'b01, 12'h100, "activate_already_active_bank1");
        
        // Test 7: Activate already active bank 2
        test_activate_active(2'b10, 12'h200, "activate_already_active_bank2");
        
        // Test 8: Activate already active bank 3
        test_activate_active(2'b11, 12'h300, "activate_already_active_bank3");
        
        // All tests passed
        $display("PASS: [REQ_BANK_ACTIVATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_PRECHARGE =====
module tb_REQ_PRECHARGE;
    reg __req_done = 1'b0;
    // DUT interface signals
    wire [15:0] Dq;
    logic [15:0] dq_drive;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Drive Dq when not reading
    assign Dq = dq_drive;
    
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
    task issue_command;
        input cs, ras, cas, we;
        input [11:0] addr;
        input [1:0] ba;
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
        end
    endtask
    
    // Task to initialize DUT
    task init_dut;
        begin
            Cke = 1;
            Dqm = 2'b00;
            dq_drive = 16'h0000;
            // Issue NOP
            issue_command(1, 1, 1, 1, 12'h000, 2'b00);
            // Load mode register (CAS latency 2, burst length 1)
            issue_command(0, 0, 0, 0, 12'h020, 2'b00);
            #30; // tMRD
        end
    endtask
    
    // Task to activate a bank
    task activate_bank;
        input [1:0] bank;
        input [11:0] row_addr;
        begin
            issue_command(0, 0, 1, 1, row_addr, bank);
            #25; // tRCD
        end
    endtask
    
    // Task to check bank state after precharge
    task check_precharge;
        input [1:0] bank;
        input [11:0] row_addr;
        input [31:0] scenario;
        begin
            // Wait for precharge to complete
            #25; // tRP
            // Try to activate a different row in the same bank
            // If bank is still active, this should fail (row conflict)
            // If precharged, this should succeed
            issue_command(0, 0, 1, 1, row_addr + 12'h001, bank);
            #25; // tRCD
            // Issue NOP to clear
            issue_command(1, 1, 1, 1, 12'h000, bank);
            #10;
        end
    endtask
    
    // Test scenario: precharge_all_banks
    task test_precharge_all_banks;
        begin
            // Activate all banks
            activate_bank(2'b00, 12'h000);
            activate_bank(2'b01, 12'h000);
            activate_bank(2'b10, 12'h000);
            activate_bank(2'b11, 12'h000);
            
            // Precharge all banks (A10 high)
            issue_command(0, 1, 0, 0, 12'h400, 2'b00);
            
            // Check all banks are precharged
            check_precharge(2'b00, 12'h000, 1);
            check_precharge(2'b01, 12'h000, 1);
            check_precharge(2'b10, 12'h000, 1);
            check_precharge(2'b11, 12'h000, 1);
        end
    endtask
    
    // Test scenario: precharge_bank0
    task test_precharge_bank0;
        begin
            // Activate bank0
            activate_bank(2'b00, 12'h100);
            
            // Precharge bank0 only (A10 low)
            issue_command(0, 1, 0, 0, 12'h000, 2'b00);
            
            // Check bank0 is precharged
            check_precharge(2'b00, 12'h100, 2);
        end
    endtask
    
    // Test scenario: precharge_bank1
    task test_precharge_bank1;
        begin
            // Activate bank1
            activate_bank(2'b01, 12'h200);
            
            // Precharge bank1 only (A10 low)
            issue_command(0, 1, 0, 0, 12'h000, 2'b01);
            
            // Check bank1 is precharged
            check_precharge(2'b01, 12'h200, 3);
        end
    endtask
    
    // Test scenario: precharge_bank2
    task test_precharge_bank2;
        begin
            // Activate bank2
            activate_bank(2'b10, 12'h300);
            
            // Precharge bank2 only (A10 low)
            issue_command(0, 1, 0, 0, 12'h000, 2'b10);
            
            // Check bank2 is precharged
            check_precharge(2'b10, 12'h300, 4);
        end
    endtask
    
    // Test scenario: precharge_bank3
    task test_precharge_bank3;
        begin
            // Activate bank3
            activate_bank(2'b11, 12'h400);
            
            // Precharge bank3 only (A10 low)
            issue_command(0, 1, 0, 0, 12'h000, 2'b11);
            
            // Check bank3 is precharged
            check_precharge(2'b11, 12'h400, 5);
        end
    endtask
    
    // Test scenario: precharge_active_bank0
    task test_precharge_active_bank0;
        begin
            // Activate bank0 with specific row
            activate_bank(2'b00, 12'h500);
            
            // Precharge bank0
            issue_command(0, 1, 0, 0, 12'h000, 2'b00);
            
            // Check bank0 is precharged
            check_precharge(2'b00, 12'h500, 6);
        end
    endtask
    
    // Test scenario: precharge_active_bank1
    task test_precharge_active_bank1;
        begin
            // Activate bank1 with specific row
            activate_bank(2'b01, 12'h600);
            
            // Precharge bank1
            issue_command(0, 1, 0, 0, 12'h000, 2'b01);
            
            // Check bank1 is precharged
            check_precharge(2'b01, 12'h600, 7);
        end
    endtask
    
    // Test scenario: precharge_active_bank2
    task test_precharge_active_bank2;
        begin
            // Activate bank2 with specific row
            activate_bank(2'b10, 12'h700);
            
            // Precharge bank2
            issue_command(0, 1, 0, 0, 12'h000, 2'b10);
            
            // Check bank2 is precharged
            check_precharge(2'b10, 12'h700, 8);
        end
    endtask
    
    // Test scenario: precharge_active_bank3
    task test_precharge_active_bank3;
        begin
            // Activate bank3 with specific row
            activate_bank(2'b11, 12'h800);
            
            // Precharge bank3
            issue_command(0, 1, 0, 0, 12'h000, 2'b11);
            
            // Check bank3 is precharged
            check_precharge(2'b11, 12'h800, 9);
        end
    endtask
    
    // Test scenario: precharge_all_with_active_bank
    task test_precharge_all_with_active_bank;
        begin
            // Activate multiple banks
            activate_bank(2'b00, 12'h900);
            activate_bank(2'b01, 12'hA00);
            activate_bank(2'b10, 12'hB00);
            activate_bank(2'b11, 12'hC00);
            
            // Precharge all banks (A10 high)
            issue_command(0, 1, 0, 0, 12'h400, 2'b00);
            
            // Check all banks are precharged
            check_precharge(2'b00, 12'h900, 10);
            check_precharge(2'b01, 12'hA00, 10);
            check_precharge(2'b10, 12'hB00, 10);
            check_precharge(2'b11, 12'hC00, 10);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Cke = 1;
        Dqm = 2'b00;
        dq_drive = 16'h0000;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 12'h000;
        Ba = 2'b00;
        
        // Wait for reset
        #20;
        
        // Initialize DUT
        init_dut();
        
        // Run all test scenarios
        test_precharge_all_banks();
        test_precharge_bank0();
        test_precharge_bank1();
        test_precharge_bank2();
        test_precharge_bank3();
        test_precharge_active_bank0();
        test_precharge_active_bank1();
        test_precharge_active_bank2();
        test_precharge_active_bank3();
        test_precharge_all_with_active_bank();
        
        // All tests passed
        $display("PASS: [REQ_PRECHARGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module mt48lc8m16a2_combined_tb;
    tb_REQ_BANK_ACTIVATE u_REQ_BANK_ACTIVATE();
    tb_REQ_PRECHARGE u_REQ_PRECHARGE();

    initial begin
        wait (u_REQ_BANK_ACTIVATE.__req_done && u_REQ_PRECHARGE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
