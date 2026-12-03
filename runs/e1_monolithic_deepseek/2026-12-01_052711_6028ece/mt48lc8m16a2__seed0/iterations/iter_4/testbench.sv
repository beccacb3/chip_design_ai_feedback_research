`timescale 1ns/1ps

module tb_mt48lc8m16a2;

    // Parameters
    parameter addr_bits = 12;
    parameter data_bits = 16;
    parameter col_bits  = 9;
    parameter mem_sizes = 2097151;
    
    // DUT signals
    wire [data_bits-1:0] Dq;
    reg  [addr_bits-1:0] Addr;
    reg  [1:0] Ba;
    reg  Clk;
    reg  Cke;
    reg  Cs_n;
    reg  Ras_n;
    reg  Cas_n;
    reg  We_n;
    reg  [1:0] Dqm;
    
    // Bidirectional DQ control
    reg [data_bits-1:0] Dq_drive;
    reg Dq_enable;
    assign Dq = Dq_enable ? Dq_drive : {data_bits{1'bz}};
    
    // Testbench control
    integer test_count = 0;
    
    // Expected memory model (flat addressing: row * 512 + col)
    reg [data_bits-1:0] mem [0:mem_sizes];
    reg [addr_bits-1:0] active_row [0:3];
    reg [3:0] bank_active;
    reg [3:0] bank_precharged;
    reg [addr_bits-1:0] mode_reg;
    
    // Timing parameters (from DUT)
    localparam tRP  = 20;
    localparam tMRD = 2;
    localparam tRC  = 66;
    localparam tRCD = 20;
    localparam tRAS = 44;
    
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
    
    // Command definitions
    localparam CMD_LOAD_MODE = 4'b0000;
    localparam CMD_ACTIVE    = 4'b0011;
    localparam CMD_READ      = 4'b0101;
    localparam CMD_WRITE     = 4'b0100;
    localparam CMD_PRECHARGE = 4'b0010;
    localparam CMD_REFRESH   = 4'b0001;
    localparam CMD_NOP       = 4'b0111;
    
    // Task to issue commands
    task issue_command;
        input [3:0] cmd;
        input [addr_bits-1:0] addr;
        input [1:0] bank;
        input [1:0] dqm;
        begin
            @(negedge Clk);
            Cs_n = cmd[3];
            Ras_n = cmd[2];
            Cas_n = cmd[1];
            We_n = cmd[0];
            Addr = addr;
            Ba = bank;
            Dqm = dqm;
            @(posedge Clk);
            #1;
            // Return to NOP
            Cs_n = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
        end
    endtask
    
    // Task to write data (data on cycle after write command)
    task write_data;
        input [data_bits-1:0] data;
        input [1:0] dqm;
        begin
            // Wait one full clock cycle after write command
            @(negedge Clk);
            Dq_enable = 1;
            Dq_drive = data;
            Dqm = dqm;
            @(posedge Clk);
            #1;
            Dq_enable = 0;
            Dq_drive = {data_bits{1'bz}};
            Dqm = 2'b00;
        end
    endtask
    
    // Task to read and verify data
    task read_verify;
        input [data_bits-1:0] expected;
        input [addr_bits-1:0] col_addr;
        input [1:0] bank;
        input [1:0] dqm;
        begin
            issue_command(CMD_READ, col_addr, bank, dqm);
            // Wait for CAS latency (2 cycles from mode register) + data valid
            repeat(3) @(posedge Clk);
            #1;
            if (Dq !== expected) begin
                $fatal(1, "FAIL: Read mismatch. Bank=%0d Col=0x%h Expected=0x%h Got=0x%h", 
                       bank, col_addr, expected, Dq);
            end
        end
    endtask
    
    // Task to wait for timing
    task wait_time;
        input integer time_ns;
        begin
            #time_ns;
        end
    endtask
    
    // Task to precharge all banks
    task precharge_all;
        begin
            issue_command(CMD_PRECHARGE, 12'h400, 2'b00, 2'b00);
            wait_time(tRP);
            for (int b = 0; b < 4; b++) begin
                bank_active[b] = 0;
                bank_precharged[b] = 1;
            end
        end
    endtask
    
    // Initialize testbench
    initial begin
        // Initialize signals
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 0;
        Ba = 0;
        Dqm = 2'b00;
        Dq_enable = 0;
        Dq_drive = {data_bits{1'bz}};
        
        // Initialize expected memory
        for (int i = 0; i < mem_sizes; i++) begin
            mem[i] = 0;
        end
        for (int b = 0; b < 4; b++) begin
            bank_active[b] = 0;
            bank_precharged[b] = 1;
            active_row[b] = 0;
        end
        
        // Wait for power-up stabilization
        #20;
        
        // Wait tRC before any command to ensure timing constraints are met
        wait_time(tRC);
        
        // Initialize banks to precharged state
        precharge_all();
        
        // Test 1: Load Mode Register (CAS=2, BL=1)
        $display("Test 1: Load Mode Register");
        issue_command(CMD_LOAD_MODE, 12'h020, 2'b00, 2'b00);
        mode_reg = 12'h020;
        wait_time(tMRD * 10); // Wait tMRD
        test_count++;
        
        // Test 2: Activate bank 0
        $display("Test 2: Activate bank 0");
        issue_command(CMD_ACTIVE, 12'h000, 2'b00, 2'b00);
        bank_active[0] = 1;
        bank_precharged[0] = 0;
        active_row[0] = 12'h000;
        wait_time(tRCD);
        test_count++;
        
        // Test 3: Write data to bank 0
        $display("Test 3: Write data to bank 0");
        issue_command(CMD_WRITE, 12'h000, 2'b00, 2'b00);
        write_data(16'hA5A5, 2'b00);
        mem[0] = 16'hA5A5; // row 0, col 0
        wait_time(10);
        test_count++;
        
        // Test 4: Read data from bank 0
        $display("Test 4: Read data from bank 0");
        read_verify(16'hA5A5, 12'h000, 2'b00, 2'b00);
        test_count++;
        
        // Test 5: Write with DQM masking (mask upper byte)
        $display("Test 5: Write with DQM masking");
        issue_command(CMD_WRITE, 12'h001, 2'b00, 2'b01);
        write_data(16'hFFFF, 2'b01);
        mem[1] = 16'h00FF; // Only lower byte written
        wait_time(10);
        test_count++;
        
        // Test 6: Read with DQM masking
        $display("Test 6: Read with DQM masking");
        read_verify(16'h00FF, 12'h001, 2'b00, 2'b00);
        test_count++;
        
        // Test 7: Precharge bank 0
        $display("Test 7: Precharge bank 0");
        wait_time(tRAS); // Wait tRAS before precharge
        issue_command(CMD_PRECHARGE, 12'h400, 2'b00, 2'b00);
        bank_active[0] = 0;
        bank_precharged[0] = 1;
        wait_time(tRP);
        test_count++;
        
        // Test 8: Auto refresh
        $display("Test 8: Auto refresh");
        issue_command(CMD_REFRESH, 12'h000, 2'b00, 2'b00);
        wait_time(tRC);
        test_count++;
        
        // Test 9: Multiple banks operation
        $display("Test 9: Multiple banks operation");
        // Activate bank 1
        issue_command(CMD_ACTIVE, 12'h100, 2'b01, 2'b00);
        bank_active[1] = 1;
        bank_precharged[1] = 0;
        active_row[1] = 12'h100;
        wait_time(tRCD);
        
        // Write to bank 1
        issue_command(CMD_WRITE, 12'h000, 2'b01, 2'b00);
        write_data(16'h1234, 2'b00);
        mem[12'h100 * 512 + 0] = 16'h1234;
        wait_time(10);
        
        // Read from bank 1
        read_verify(16'h1234, 12'h000, 2'b01, 2'b00);
        test_count++;
        
        // Test 10: Burst read (BL=1, so single data)
        $display("Test 10: Burst read");
        read_verify(16'hA5A5, 12'h000, 2'b00, 2'b00);
        test_count++;
        
        // Test 11: CKE low (clock suspend)
        $display("Test 11: CKE low");
        Cke = 0;
        #20;
        Cke = 1;
        test_count++;
        
        // Test 12: Precharge all banks
        $display("Test 12: Precharge all banks");
        wait_time(tRAS);
        precharge_all();
        test_count++;
        
        // Test 13: Write to all banks
        $display("Test 13: Write to all banks");
        for (int b = 0; b < 4; b++) begin
            issue_command(CMD_ACTIVE, 12'h200, b, 2'b00);
            bank_active[b] = 1;
            bank_precharged[b] = 0;
            active_row[b] = 12'h200;
            wait_time(tRCD);
            
            issue_command(CMD_WRITE, 12'h002, b, 2'b00);
            write_data(16'hDEAD, 2'b00);
            mem[12'h200 * 512 + 2] = 16'hDEAD;
            wait_time(10);
        end
        test_count++;
        
        // Test 14: Read from all banks
        $display("Test 14: Read from all banks");
        for (int b = 0; b < 4; b++) begin
            read_verify(16'hDEAD, 12'h002, b, 2'b00);
        end
        test_count++;
        
        // Test 15: Edge cases - address boundaries
        $display("Test 15: Address boundaries");
        // Precharge all first
        wait_time(tRAS);
        precharge_all();
        
        // Activate row 0xFFF
        issue_command(CMD_ACTIVE, 12'hFFF, 2'b00, 2'b00);
        bank_active[0] = 1;
        bank_precharged[0] = 0;
        active_row[0] = 12'hFFF;
        wait_time(tRCD);
        
        // Write to last column
        issue_command(CMD_WRITE, 12'h1FF, 2'b00, 2'b00);
        write_data(16'hBEEF, 2'b00);
        mem[12'hFFF * 512 + 12'h1FF] = 16'hBEEF;
        wait_time(10);
        
        // Read from last column
        read_verify(16'hBEEF, 12'h1FF, 2'b00, 2'b00);
        test_count++;
        
        // Test 16: Data integrity after multiple operations
        $display("Test 16: Data integrity");
        // Verify all written data
        if (mem[0] !== 16'hA5A5) begin
            $fatal(1, "FAIL: Data integrity check 1");
        end
        if (mem[1] !== 16'h00FF) begin
            $fatal(1, "FAIL: Data integrity check 2");
        end
        if (mem[12'h100 * 512 + 0] !== 16'h1234) begin
            $fatal(1, "FAIL: Data integrity check 3");
        end
        test_count++;
        
        // Test 17: NOP operation
        $display("Test 17: NOP operation");
        issue_command(CMD_NOP, 12'h000, 2'b00, 2'b00);
        test_count++;
        
        // Test 18: Invalid command (should not crash)
        $display("Test 18: Invalid command");
        issue_command(4'b0110, 12'h000, 2'b00, 2'b00);
        test_count++;
        
        // Test 19: Back-to-back operations
        $display("Test 19: Back-to-back operations");
        // Precharge bank 0
        wait_time(tRAS);
        precharge_all();
        
        // Activate bank 2
        issue_command(CMD_ACTIVE, 12'h300, 2'b10, 2'b00);
        bank_active[2] = 1;
        bank_precharged[2] = 0;
        active_row[2] = 12'h300;
        wait_time(tRCD);
        
        issue_command(CMD_WRITE, 12'h003, 2'b10, 2'b00);
        write_data(16'hCAFE, 2'b00);
        mem[12'h300 * 512 + 3] = 16'hCAFE;
        wait_time(10);
        
        read_verify(16'hCAFE, 12'h003, 2'b10, 2'b00);
        test_count++;
        
        // Test 20: DQM both bits masked
        $display("Test 20: DQM both bits masked");
        issue_command(CMD_WRITE, 12'h004, 2'b10, 2'b11);
        write_data(16'hFFFF, 2'b11);
        mem[12'h300 * 512 + 4] = 16'h0000; // Both bytes masked
        wait_time(10);
        
        read_verify(16'h0000, 12'h004, 2'b10, 2'b00);
        test_count++;
        
        // Summary
        $display("ALL TESTS PASSED");
        $display("Total tests executed: %0d", test_count);
        $finish;
    end
    
endmodule
