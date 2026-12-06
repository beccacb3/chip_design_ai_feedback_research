`timescale 1ns/1ps

module tb_REQ_PRECHARGE;
    // DUT interface
    wire [15:0] Dq;
    logic [15:0] dq_drive;
    logic dq_enable;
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
    logic [15:0] read_data_out;
    logic [15:0] expected_data;
    logic [11:0] test_row;
    logic [8:0]  test_col;
    logic [1:0]  test_bank;
    
    // Drive Dq as tri-state
    assign Dq = dq_enable ? dq_drive : 16'bz;
    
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
        input cs, ras, cas, we;
        input [11:0] addr;
        input [1:0] ba;
        input cke;
        begin
            @(negedge Clk);
            Cs_n = cs;
            Ras_n = ras;
            Cas_n = cas;
            We_n = we;
            Addr = addr;
            Ba = ba;
            Cke = cke;
            Dqm = 2'b00;
        end
    endtask
    
    // Task to activate a bank
    task automatic activate_bank;
        input [1:0] bank;
        input [11:0] row;
        begin
            issue_command(0, 0, 1, 1, row, bank, 1);
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to precharge
    task automatic precharge;
        input a10;
        input [1:0] bank;
        begin
            issue_command(0, 0, 1, 0, {a10, 11'b0}, bank, 1);
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to write data
    task automatic write_data;
        input [1:0] bank;
        input [8:0] col;
        input [15:0] data;
        begin
            issue_command(0, 1, 0, 0, {3'b0, col}, bank, 1);
            @(negedge Clk);
            dq_enable = 1;
            dq_drive = data;
            @(posedge Clk);
            #1;
            dq_enable = 0;
            dq_drive = 16'bz;
        end
    endtask
    
    // Task to read data
    task automatic read_data;
        input [1:0] bank;
        input [8:0] col;
        output [15:0] data_out;
        begin
            issue_command(0, 1, 0, 1, {3'b0, col}, bank, 1);
            // Wait for CAS latency (assume 2 cycles)
            repeat(2) @(posedge Clk);
            #1;
            data_out = Dq;
        end
    endtask
    
    // Task to load mode register (set CAS latency = 2, burst length = 1)
    task automatic load_mode_reg;
        begin
            issue_command(0, 0, 0, 0, 12'h020, 2'b00, 1);
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to initialize SDRAM
    task automatic init_sdram;
        begin
            // Initial state
            Cke = 1;
            Cs_n = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
            dq_enable = 0;
            dq_drive = 16'bz;
            Dqm = 2'b00;
            Addr = 0;
            Ba = 0;
            
            // Wait for stabilization
            repeat(10) @(posedge Clk);
            #1;
            
            // Load mode register
            load_mode_reg();
            
            // Precharge all banks
            precharge(1, 2'b00);
            
            // Wait for tRP
            #20;
        end
    endtask
    
    // Test: Precharge all banks
    task automatic test_precharge_all_banks;
        begin
            $display("Testing precharge_all_banks...");
            
            // Activate all banks
            for (int i = 0; i < 4; i++) begin
                activate_bank(i[1:0], 12'h000);
            end
            
            // Wait for tRAS before precharge
            #44;
            
            // Precharge all banks
            precharge(1, 2'b00);
            
            // Wait for tRP
            #20;
            
            // Try to activate a row in each bank - should succeed
            for (int i = 0; i < 4; i++) begin
                activate_bank(i[1:0], 12'h001);
            end
            
            // Wait for tRAS before precharge
            #44;
            
            // Precharge all again
            precharge(1, 2'b00);
            #20;
        end
    endtask
    
    // Test: Precharge single bank
    task automatic test_precharge_single_bank;
        input [1:0] bank;
        input [8*8:0] test_name;
        begin
            $display("Testing %s...", test_name);
            
            // Activate the bank
            activate_bank(bank, 12'h002);
            
            // Wait for tRAS before precharge
            #44;
            
            // Precharge only this bank
            precharge(0, bank);
            
            // Wait for tRP
            #20;
            
            // Activate again - should succeed
            activate_bank(bank, 12'h003);
            
            // Wait for tRAS before precharge
            #44;
            
            // Precharge again
            precharge(0, bank);
            #20;
        end
    endtask
    
    // Test: Precharge active bank
    task automatic test_precharge_active_bank;
        input [1:0] bank;
        input [8*8:0] test_name;
        begin
            $display("Testing %s...", test_name);
            
            // Activate the bank
            activate_bank(bank, 12'h004);
            
            // Write data
            write_data(bank, 9'h000, 16'hA5A5);
            
            // Wait for tRAS before precharge
            #44;
            
            // Precharge the active bank
            precharge(0, bank);
            
            // Wait for tRP
            #20;
            
            // Activate again and read back
            activate_bank(bank, 12'h004);
            read_data(bank, 9'h000, read_data_out);
            
            if (read_data_out !== 16'hA5A5) begin
                $fatal(1, "FAIL: [REQ_PRECHARGE] Data mismatch after precharge active bank %0d: expected %h, got %h", bank, 16'hA5A5, read_data_out);
            end
            
            // Wait for tRAS before precharge
            #44;
            
            // Precharge again
            precharge(0, bank);
            #20;
        end
    endtask
    
    // Test: Precharge all with active bank
    task automatic test_precharge_all_with_active_bank;
        begin
            $display("Testing precharge_all_with_active_bank...");
            
            // Activate bank 0
            activate_bank(2'b00, 12'h005);
            
            // Write data
            write_data(2'b00, 9'h001, 16'h3C3C);
            
            // Wait for tRAS before precharge
            #44;
            
            // Precharge all banks
            precharge(1, 2'b00);
            
            // Wait for tRP
            #20;
            
            // Activate bank 0 again and read back
            activate_bank(2'b00, 12'h005);
            read_data(2'b00, 9'h001, read_data_out);
            
            if (read_data_out !== 16'h3C3C) begin
                $fatal(1, "FAIL: [REQ_PRECHARGE] Data mismatch after precharge all with active bank: expected %h, got %h", 16'h3C3C, read_data_out);
            end
            
            // Wait for tRAS before precharge
            #44;
            
            // Precharge all again
            precharge(1, 2'b00);
            #20;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        init_sdram();
        
        // Test precharge all banks
        test_precharge_all_banks();
        
        // Test precharge single banks
        test_precharge_single_bank(2'b00, "precharge_bank0");
        test_precharge_single_bank(2'b01, "precharge_bank1");
        test_precharge_single_bank(2'b10, "precharge_bank2");
        test_precharge_single_bank(2'b11, "precharge_bank3");
        
        // Test precharge active banks
        test_precharge_active_bank(2'b00, "precharge_active_bank0");
        test_precharge_active_bank(2'b01, "precharge_active_bank1");
        test_precharge_active_bank(2'b10, "precharge_active_bank2");
        test_precharge_active_bank(2'b11, "precharge_active_bank3");
        
        // Test precharge all with active bank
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
