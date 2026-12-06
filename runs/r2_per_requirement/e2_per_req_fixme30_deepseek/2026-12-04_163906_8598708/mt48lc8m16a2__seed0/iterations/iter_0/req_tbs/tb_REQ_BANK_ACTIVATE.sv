`timescale 1ns/1ps

module tb_REQ_BANK_ACTIVATE;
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
            Cke = 1; Dqm = 2'b00; Addr = 0; Ba = 0; Dq = 16'hZ;
            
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
    
    // Task to check bank state after activate
    task check_activate;
        input [1:0] bank;
        input [11:0] row_addr;
        input integer expected_state; // 1=active, 0=precharged
        begin
            // Wait for activation to complete
            #20; // tRCD time
            
            // Check via read command (should work if active)
            issue_command(bank, {row_addr[11:9], 3'b000, 3'b000}, 0, 1, 0, 1); // READ
            issue_nop();
            #10;
            
            // If bank is active, read should be in progress
            // If not active, this would be invalid
            // We'll check by attempting to activate same bank again
            issue_command(bank, row_addr + 12'h001, 0, 0, 1, 1); // ACT
            #1;
            
            // Check if activation was accepted (no fatal from DUT)
            // This is a basic check - we'll verify state through subsequent operations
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
            issue_command(bank, 12'h400, 0, 0, 1, 0); // PRE
            issue_nop();
            #20; // tRP
            
            // Activate bank
            issue_command(bank, row_addr, 0, 0, 1, 1); // ACT
            issue_nop();
            
            // Verify activation by attempting read
            issue_command(bank, {row_addr[11:9], 3'b000, 3'b000}, 0, 1, 0, 1); // READ
            issue_nop();
            #10;
            
            // Check that Dq is not high-Z (data being driven)
            if (Dq === 16'hZ) begin
                $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] %s - Dq not driven after read from activated bank", test_name);
            end
            
            // Precharge to clean up
            issue_command(bank, 12'h400, 0, 0, 1, 0); // PRE
            issue_nop();
            #20;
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
            
            // Activate bank first
            issue_command(bank, row_addr, 0, 0, 1, 1); // ACT
            issue_nop();
            #20; // tRCD
            
            // Try to activate same bank again (should be invalid)
            // DUT should not change state or cause issues
            issue_command(bank, row_addr + 12'h002, 0, 0, 1, 1); // ACT again
            issue_nop();
            #1;
            
            // Verify original row is still active by reading
            issue_command(bank, {row_addr[11:9], 3'b000, 3'b000}, 0, 1, 0, 1); // READ
            issue_nop();
            #10;
            
            // Check data is driven
            if (Dq === 16'hZ) begin
                $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] %s - Dq not driven after read from active bank", test_name);
            end
            
            // Precharge to clean up
            issue_command(bank, 12'h400, 0, 0, 1, 0); // PRE
            issue_nop();
            #20;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Dq = 16'hZ;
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Testbench timeout");
    end

endmodule
