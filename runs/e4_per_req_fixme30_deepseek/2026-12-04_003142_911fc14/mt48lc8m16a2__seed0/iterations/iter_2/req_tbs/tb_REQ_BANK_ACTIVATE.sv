`timescale 1ns/1ps

module tb_REQ_BANK_ACTIVATE;
    // DUT interface signals
    wire [15:0] Dq;
    reg  [15:0] Dq_drive;
    reg         Dq_drive_en;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Drive Dq only when testbench wants to write
    assign Dq = Dq_drive_en ? Dq_drive : 16'hZ;
    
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
            Dq_drive_en = 0;
            Dq_drive = 16'hZ;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to issue NOP
    task nop;
        begin
            issue_command(2'b00, 12'h000, 1, 1, 1, 1);
        end
    endtask
    
    // Task to issue activate command
    task activate;
        input [1:0] bank;
        input [11:0] row_addr;
        begin
            issue_command(bank, row_addr, 0, 0, 1, 1);
        end
    endtask
    
    // Task to issue precharge command
    task precharge;
        input [1:0] bank;
        begin
            issue_command(bank, 12'h400, 0, 1, 0, 1);
        end
    endtask
    
    // Task to issue load mode register command
    task load_mode_reg;
        input [11:0] mode;
        begin
            issue_command(2'b00, mode, 0, 0, 0, 0);
        end
    endtask
    
    // Task to wait for tRP (20ns = 2 clock cycles)
    task wait_tRP;
        begin
            repeat (2) nop();
        end
    endtask
    
    // Task to wait for tRCD (20ns = 2 clock cycles)
    task wait_tRCD;
        begin
            repeat (2) nop();
        end
    endtask
    
    // Task to initialize DUT
    task init_dut;
        begin
            // Issue NOPs to stabilize
            repeat (3) nop();
            
            // Precharge all banks
            precharge(2'b00);
            wait_tRP();
            precharge(2'b01);
            wait_tRP();
            precharge(2'b10);
            wait_tRP();
            precharge(2'b11);
            wait_tRP();
            
            // Load mode register: CAS latency=2, burst length=1
            // Mode register bits: [6:4]=CAS latency (010=2), [2:0]=burst length (000=1)
            load_mode_reg(12'b000000100000);
            repeat (2) nop(); // Wait tMRD
        end
    endtask
    
    // Task to verify activation of a specific bank
    task verify_activate;
        input [1:0] bank;
        input [11:0] row_addr;
        input integer test_id;
        begin
            // Issue activate command
            activate(bank, row_addr);
            
            // Wait for tRCD
            wait_tRCD();
            
            // Issue READ command to verify bank is active
            issue_command(bank, {3'b000, row_addr[8:0]}, 0, 1, 0, 1); // READ command
            #1;
            
            // Wait for CAS latency (2 clock cycles)
            repeat (2) nop();
            #1;
            
            // Check that data bus is driven (indicating successful read)
            if (Dq === 16'hZ) begin
                $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d activation failed - data bus not driven after read", bank);
            end
        end
    endtask
    
    // Task to verify activation of already active bank
    task verify_activate_active;
        input [1:0] bank;
        input [11:0] row_addr;
        input integer test_id;
        begin
            // First activate the bank
            activate(bank, row_addr);
            wait_tRCD();
            
            // Try to activate same bank again - should be invalid
            activate(bank, row_addr + 12'h001);
            wait_tRCD();
            
            // Verify the original row is still active by reading from it
            issue_command(bank, {3'b000, row_addr[8:0]}, 0, 1, 0, 1); // READ command
            #1;
            
            // Wait for CAS latency
            repeat (2) nop();
            #1;
            
            // Check that data bus is driven (indicating original row still active)
            if (Dq === 16'hZ) begin
                $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d activation failed - data bus not driven after read", bank);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Dq_drive = 16'hZ;
        Dq_drive_en = 0;
        Addr = 12'h000;
        Ba = 2'b00;
        Cke = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        
        // Wait for reset/initialization
        #20;
        
        // Initialize DUT
        init_dut();
        
        // Test 1: Activate bank 0 from precharged state
        test_num = 1;
        $display("Test %0d: Activate bank 0 from precharged", test_num);
        verify_activate(2'b00, 12'h000, test_num);
        
        // Precharge bank 0 for next test
        precharge(2'b00);
        wait_tRP();
        
        // Test 2: Activate bank 1 from precharged state
        test_num = 2;
        $display("Test %0d: Activate bank 1 from precharged", test_num);
        verify_activate(2'b01, 12'h100, test_num);
        
        // Precharge bank 1
        precharge(2'b01);
        wait_tRP();
        
        // Test 3: Activate bank 2 from precharged state
        test_num = 3;
        $display("Test %0d: Activate bank 2 from precharged", test_num);
        verify_activate(2'b10, 12'h200, test_num);
        
        // Precharge bank 2
        precharge(2'b10);
        wait_tRP();
        
        // Test 4: Activate bank 3 from precharged state
        test_num = 4;
        $display("Test %0d: Activate bank 3 from precharged", test_num);
        verify_activate(2'b11, 12'h300, test_num);
        
        // Precharge bank 3
        precharge(2'b11);
        wait_tRP();
        
        // Test 5: Activate already active bank 0
        test_num = 5;
        $display("Test %0d: Activate already active bank 0", test_num);
        verify_activate_active(2'b00, 12'h000, test_num);
        
        // Precharge bank 0
        precharge(2'b00);
        wait_tRP();
        
        // Test 6: Activate already active bank 1
        test_num = 6;
        $display("Test %0d: Activate already active bank 1", test_num);
        verify_activate_active(2'b01, 12'h100, test_num);
        
        // Precharge bank 1
        precharge(2'b01);
        wait_tRP();
        
        // Test 7: Activate already active bank 2
        test_num = 7;
        $display("Test %0d: Activate already active bank 2", test_num);
        verify_activate_active(2'b10, 12'h200, test_num);
        
        // Precharge bank 2
        precharge(2'b10);
        wait_tRP();
        
        // Test 8: Activate already active bank 3
        test_num = 8;
        $display("Test %0d: Activate already active bank 3", test_num);
        verify_activate_active(2'b11, 12'h300, test_num);
        
        // Precharge bank 3
        precharge(2'b11);
        wait_tRP();
        
        // All tests passed
        $display("PASS: [REQ_BANK_ACTIVATE]");
        $finish;
    end
    
    // Monitor for unexpected behavior
    always @(posedge Clk) begin
        // Check for any unexpected fatal conditions
        if (Cs_n == 0 && Ras_n == 0 && Cas_n == 0 && We_n == 0) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Invalid command combination detected");
        end
    end
    
endmodule
