`timescale 1ns/1ps

module tb_REQ_PRECHARGE;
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
    task issue_command;
        input logic cs, ras, cas, we;
        input logic [11:0] addr;
        input logic [1:0] ba;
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
            Dq = 16'h0000;
            // Issue NOP
            issue_command(1, 1, 1, 1, 12'h000, 2'b00);
            // Load mode register (CAS latency 2, burst length 1)
            issue_command(0, 0, 0, 0, 12'h020, 2'b00);
            #20;
        end
    endtask
    
    // Task to activate a bank
    task activate_bank;
        input logic [1:0] bank;
        input logic [11:0] row_addr;
        begin
            issue_command(0, 0, 1, 1, row_addr, bank);
            #20; // tRCD
        end
    endtask
    
    // Task to check bank state after precharge
    task check_precharge;
        input logic [1:0] bank;
        input logic [11:0] expected_row;
        input logic expected_active;
        input string scenario;
        begin
            // Wait for precharge to complete
            #25; // tRP
            // Check via read command - should fail if bank not precharged
            // Issue read command to the bank
            issue_command(0, 1, 0, 1, 12'h000, bank);
            #10;
            // If bank is precharged, read should not produce data (Dq should be high-Z)
            // We can't directly check internal state, so we verify behavior
            // A read from precharged bank should not output data
            if (Dq !== 16'hzzzz) begin
                $fatal(1, "FAIL: [REQ_PRECHARGE] %s - Bank %0d not precharged correctly", scenario, bank);
            end
            // Issue NOP to clear
            issue_command(1, 1, 1, 1, 12'h000, bank);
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
            check_precharge(2'b00, 12'h000, 0, "precharge_all_banks");
            check_precharge(2'b01, 12'h000, 0, "precharge_all_banks");
            check_precharge(2'b10, 12'h000, 0, "precharge_all_banks");
            check_precharge(2'b11, 12'h000, 0, "precharge_all_banks");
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
            check_precharge(2'b00, 12'h100, 0, "precharge_bank0");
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
            check_precharge(2'b01, 12'h200, 0, "precharge_bank1");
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
            check_precharge(2'b10, 12'h300, 0, "precharge_bank2");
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
            check_precharge(2'b11, 12'h400, 0, "precharge_bank3");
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
            check_precharge(2'b00, 12'h500, 0, "precharge_active_bank0");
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
            check_precharge(2'b01, 12'h600, 0, "precharge_active_bank1");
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
            check_precharge(2'b10, 12'h700, 0, "precharge_active_bank2");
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
            check_precharge(2'b11, 12'h800, 0, "precharge_active_bank3");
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
            check_precharge(2'b00, 12'h900, 0, "precharge_all_with_active_bank");
            check_precharge(2'b01, 12'hA00, 0, "precharge_all_with_active_bank");
            check_precharge(2'b10, 12'hB00, 0, "precharge_all_with_active_bank");
            check_precharge(2'b11, 12'hC00, 0, "precharge_all_with_active_bank");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Cke = 1;
        Dqm = 2'b00;
        Dq = 16'h0000;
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_PRECHARGE] Testbench timeout");
    end

endmodule
