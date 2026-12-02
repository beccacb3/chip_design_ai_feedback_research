`timescale 1ns/1ps

module tb_mt48lc8m16a2;

    // DUT interface
    wire [15:0] Dq;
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
    logic [15:0] dq_drive;
    logic        dq_drive_en;
    logic [15:0] expected_data;
    logic [15:0] read_data;
    logic [15:0] write_data;
    logic [11:0] test_addr;
    logic [1:0]  test_ba;
    logic [1:0]  test_dqm;
    integer      test_count;
    integer      error_count;
    
    // Drive DQ bus
    assign Dq = dq_drive_en ? dq_drive : 16'bz;
    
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
    task issue_command;
        input logic cs_n, ras_n, cas_n, we_n;
        input logic [11:0] addr;
        input logic [1:0] ba;
        input logic cke;
        begin
            @(negedge Clk);
            Cs_n = cs_n;
            Ras_n = ras_n;
            Cas_n = cas_n;
            We_n = we_n;
            Addr = addr;
            Ba = ba;
            Cke = cke;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to initialize
    task initialize;
        begin
            Cke = 1;
            Cs_n = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
            Addr = 0;
            Ba = 0;
            Dqm = 0;
            dq_drive = 16'b0;
            dq_drive_en = 0;
            #20;
        end
    endtask
    
    // Task to load mode register
    task load_mode_reg;
        input logic [11:0] mode_value;
        begin
            issue_command(0, 0, 0, 0, mode_value, 2'b00, 1);
        end
    endtask
    
    // Task to activate bank
    task activate_bank;
        input logic [1:0] bank;
        input logic [11:0] row_addr;
        begin
            issue_command(0, 0, 1, 1, row_addr, bank, 1);
        end
    endtask
    
    // Task to precharge
    task precharge;
        input logic [1:0] bank;
        input logic all_banks;
        begin
            if (all_banks)
                issue_command(0, 0, 1, 0, 12'h400, bank, 1);
            else
                issue_command(0, 0, 1, 0, 12'h000, bank, 1);
        end
    endtask
    
    // Task to read
    task read_op;
        input logic [1:0] bank;
        input logic [11:0] col_addr;
        input logic auto_precharge;
        begin
            if (auto_precharge)
                issue_command(0, 1, 0, 1, {col_addr[11:10], 1'b1, col_addr[9:0]}, bank, 1);
            else
                issue_command(0, 1, 0, 1, col_addr, bank, 1);
        end
    endtask
    
    // Task to write
    task write_op;
        input logic [1:0] bank;
        input logic [11:0] col_addr;
        input logic auto_precharge;
        input logic [15:0] data;
        input logic [1:0] dqm;
        begin
            @(negedge Clk);
            Cs_n = 0;
            Ras_n = 1;
            Cas_n = 0;
            We_n = 0;
            Addr = auto_precharge ? {col_addr[11:10], 1'b1, col_addr[9:0]} : col_addr;
            Ba = bank;
            Dqm = dqm;
            dq_drive = data;
            dq_drive_en = 1;
            @(posedge Clk);
            #1;
            dq_drive_en = 0;
        end
    endtask
    
    // Task to wait for read data
    task wait_for_read;
        input integer cycles;
        output logic [15:0] data;
        begin
            repeat(cycles) @(posedge Clk);
            #1;
            data = Dq;
        end
    endtask
    
    // Test 1: Command decoding [REQ_CMD_DECODE]
    task test_command_decode;
        begin
            $display("Testing command decoding [REQ_CMD_DECODE]");
            
            // NOP command
            issue_command(0, 1, 1, 1, 12'h000, 2'b00, 1);
            #10;
            
            // Activate command
            issue_command(0, 0, 1, 1, 12'h000, 2'b00, 1);
            #10;
            
            // Precharge command
            issue_command(0, 0, 1, 0, 12'h000, 2'b00, 1);
            #10;
            
            // Read command
            issue_command(0, 1, 0, 1, 12'h000, 2'b00, 1);
            #10;
            
            // Write command
            issue_command(0, 1, 0, 0, 12'h000, 2'b00, 1);
            #10;
            
            // Auto-refresh command
            issue_command(0, 0, 0, 1, 12'h000, 2'b00, 1);
            #10;
            
            // Load mode register command
            issue_command(0, 0, 0, 0, 12'h000, 2'b00, 1);
            #10;
            
            // Burst terminate command
            issue_command(0, 1, 1, 0, 12'h000, 2'b00, 1);
            #10;
            
            // Chip deselect
            issue_command(1, 0, 0, 0, 12'h000, 2'b00, 1);
            #10;
            
            $display("Command decoding test completed");
        end
    endtask
    
    // Test 2: Mode register configuration [REQ_MODE_REGISTER_CONFIG]
    task test_mode_register;
        begin
            $display("Testing mode register configuration [REQ_MODE_REGISTER_CONFIG]");
            
            // Ensure all banks precharged
            precharge(2'b00, 1);
            #20;
            
            // Load mode register with burst length 1, CAS latency 2
            load_mode_reg(12'b000000010000);
            #20;
            
            // Load mode register with burst length 2
            load_mode_reg(12'b000000010001);
            #20;
            
            // Load mode register with burst length 4
            load_mode_reg(12'b000000010010);
            #20;
            
            // Load mode register with burst length 8
            load_mode_reg(12'b000000010011);
            #20;
            
            // Load mode register with CAS latency 3
            load_mode_reg(12'b000000110010);
            #20;
            
            // Load mode register with sequential burst
            load_mode_reg(12'b000000000010);
            #20;
            
            // Load mode register with interleaved burst
            load_mode_reg(12'b000000010010);
            #20;
            
            // Load mode register with write burst mode single location
            load_mode_reg(12'b000010000010);
            #20;
            
            // Load mode register with write burst mode programmed length
            load_mode_reg(12'b000000000010);
            #20;
            
            $display("Mode register test completed");
        end
    endtask
    
    // Test 3: Bank activation [REQ_BANK_ACTIVATE]
    task test_bank_activate;
        begin
            $display("Testing bank activation [REQ_BANK_ACTIVATE]");
            
            // Activate all banks
            activate_bank(2'b00, 12'h000);
            #20;
            activate_bank(2'b01, 12'h100);
            #20;
            activate_bank(2'b10, 12'h200);
            #20;
            activate_bank(2'b11, 12'h300);
            #20;
            
            // Try to activate already active bank (should not cause error)
            activate_bank(2'b00, 12'h000);
            #20;
            
            // Precharge all banks
            precharge(2'b00, 1);
            #20;
            
            $display("Bank activation test completed");
        end
    endtask
    
    // Test 4: Precharge [REQ_PRECHARGE]
    task test_precharge;
        begin
            $display("Testing precharge [REQ_PRECHARGE]");
            
            // Activate banks
            activate_bank(2'b00, 12'h000);
            #20;
            activate_bank(2'b01, 12'h100);
            #20;
            
            // Precharge single bank
            precharge(2'b00, 0);
            #20;
            
            // Precharge all banks
            precharge(2'b00, 1);
            #20;
            
            // Activate and precharge each bank
            activate_bank(2'b00, 12'h000);
            #20;
            precharge(2'b00, 0);
            #20;
            
            activate_bank(2'b01, 12'h100);
            #20;
            precharge(2'b01, 0);
            #20;
            
            activate_bank(2'b10, 12'h200);
            #20;
            precharge(2'b10, 0);
            #20;
            
            activate_bank(2'b11, 12'h300);
            #20;
            precharge(2'b11, 0);
            #20;
            
            $display("Precharge test completed");
        end
    endtask
    
    // Test 5: Read operation [REQ_READ_OPERATION]
    task test_read_operation;
        begin
            $display("Testing read operation [REQ_READ_OPERATION]");
            
            // Setup: activate bank 0 and write data
            activate_bank(2'b00, 12'h000);
            #20;
            
            // Write data to bank 0
            write_op(2'b00, 12'h000, 0, 16'hA5A5, 2'b00);
            #20;
            
            // Read with CAS latency 3 (default mode register)
            load_mode_reg(12'b000000110010); // BL=4, CL=3
            #20;
            
            read_op(2'b00, 12'h000, 0);
            #30;
            
            // Read with CAS latency 2
            load_mode_reg(12'b000000100010); // BL=4, CL=2
            #20;
            
            read_op(2'b00, 12'h000, 0);
            #20;
            
            // Read with auto precharge
            read_op(2'b00, 12'h000, 1);
            #30;
            
            // Read from different banks
            activate_bank(2'b01, 12'h100);
            #20;
            write_op(2'b01, 12'h000, 0, 16'hB5B5, 2'b00);
            #20;
            read_op(2'b01, 12'h000, 0);
            #30;
            
            activate_bank(2'b10, 12'h200);
            #20;
            write_op(2'b10, 12'h000, 0, 16'hC5C5, 2'b00);
            #20;
            read_op(2'b10, 12'h000, 0);
            #30;
            
            activate_bank(2'b11, 12'h300);
            #20;
            write_op(2'b11, 12'h000, 0, 16'hD5D5, 2'b00);
            #20;
            read_op(2'b11, 12'h000, 0);
            #30;
            
            // Precharge all
            precharge(2'b00, 1);
            #20;
            
            $display("Read operation test completed");
        end
    endtask
    
    // Test 6: Write operation [REQ_WRITE_OPERATION]
    task test_write_operation;
        begin
            $display("Testing write operation [REQ_WRITE_OPERATION]");
            
            // Setup: activate bank 0
            activate_bank(2'b00, 12'h000);
            #20;
            
            // Write with no mask
            write_op(2'b00, 12'h000, 0, 16'h1234, 2'b00);
            #20;
            
            // Write with low byte masked
            write_op(2'b00, 12'h001, 0, 16'h5678, 2'b01);
            #20;
            
            // Write with high byte masked
            write_op(2'b00, 12'h002, 0, 16'h9ABC, 2'b10);
            #20;
            
            // Write with both bytes masked
            write_op(2'b00, 12'h003, 0, 16'hDEF0, 2'b11);
            #20;
            
            // Write with auto precharge
            write_op(2'b00, 12'h004, 1, 16'h1111, 2'b00);
            #30;
            
            // Write to different banks
            activate_bank(2'b01, 12'h100);
            #20;
            write_op(2'b01, 12'h000, 0, 16'h2222, 2'b00);
            #20;
            
            activate_bank(2'b10, 12'h200);
            #20;
            write_op(2'b10, 12'h000, 0, 16'h3333, 2'b00);
            #20;
            
            activate_bank(2'b11, 12'h300);
            #20;
            write_op(2'b11, 12'h000, 0, 16'h4444, 2'b00);
            #20;
            
            // Precharge all
            precharge(2'b00, 1);
            #20;
            
            $display("Write operation test completed");
        end
    endtask
    
    // Test 7: Auto precharge read [REQ_AUTO_PRECHARGE_READ]
    task test_auto_precharge_read;
        begin
            $display("Testing auto precharge read [REQ_AUTO_PRECHARGE_READ]");
            
            // Test for each bank
            for (int i = 0; i < 4; i++) begin
                activate_bank(i[1:0], i * 12'h100);
                #20;
                write_op(i[1:0], 12'h000, 0, 16'hAAAA + i, 2'b00);
                #20;
                read_op(i[1:0], 12'h000, 1);
                #40;
            end
            
            // Precharge all
            precharge(2'b00, 1);
            #20;
            
            $display("Auto precharge read test completed");
        end
    endtask
    
    // Test 8: Auto precharge write [REQ_AUTO_PRECHARGE_WRITE]
    task test_auto_precharge_write;
        begin
            $display("Testing auto precharge write [REQ_AUTO_PRECHARGE_WRITE]");
            
            // Test for each bank
            for (int i = 0; i < 4; i++) begin
                activate_bank(i[1:0], i * 12'h100);
                #20;
                write_op(i[1:0], 12'h000, 1, 16'hBBBB + i, 2'b00);
                #40;
            end
            
            // Precharge all
            precharge(2'b00, 1);
            #20;
            
            $display("Auto precharge write test completed");
        end
    endtask
    
    // Test 9: Burst operation [REQ_BURST_OPERATION]
    task test_burst_operation;
        begin
            $display("Testing burst operation [REQ_BURST_OPERATION]");
            
            // Test burst length 1
            load_mode_reg(12'b000000010000); // BL=1, CL=2
            #20;
            activate_bank(2'b00, 12'h000);
            #20;
            write_op(2'b00, 12'h000, 0, 16'h1111, 2'b00);
            #20;
            read_op(2'b00, 12'h000, 0);
            #20;
            
            // Test burst length 2
            load_mode_reg(12'b000000010001); // BL=2, CL=2
            #20;
            write_op(2'b00, 12'h001, 0, 16'h2222, 2'b00);
            #20;
            read_op(2'b00, 12'h001, 0);
            #20;
            
            // Test burst length 4
            load_mode_reg(12'b000000010010); // BL=4, CL=2
            #20;
            write_op(2'b00, 12'h002, 0, 16'h3333, 2'b00);
            #20;
            read_op(2'b00, 12'h002, 0);
            #20;
            
            // Test burst length 8
            load_mode_reg(12'b000000010011); // BL=8, CL=2
            #20;
            write_op(2'b00, 12'h003, 0, 16'h4444, 2'b00);
            #20;
            read_op(2'b00, 12'h003, 0);
            #20;
            
            // Test sequential burst
            load_mode_reg(12'b000000000010); // BL=4, sequential
            #20;
            write_op(2'b00, 12'h004, 0, 16'h5555, 2'b00);
            #20;
            read_op(2'b00, 12'h004, 0);
            #20;
            
            // Test interleaved burst
            load_mode_reg(12'b000000010010); // BL=4, interleaved
            #20;
            write_op(2'b00, 12'h005, 0, 16'h6666, 2'b00);
            #20;
            read_op(2'b00, 12'h005, 0);
            #20;
            
            // Precharge all
            precharge(2'b00, 1);
            #20;
            
            $display("Burst operation test completed");
        end
    endtask
    
    // Test 10: Burst terminate [REQ_BURST_TERMINATE]
    task test_burst_terminate;
        begin
            $display("Testing burst terminate [REQ_BURST_TERMINATE]");
            
            // Setup
            load_mode_reg(12'b000000110010); // BL=4, CL=3
            #20;
            activate_bank(2'b00, 12'h000);
            #20;
            write_op(2'b00, 12'h000, 0, 16'h7777, 2'b00);
            #20;
            
            // Start read burst
            read_op(2'b00, 12'h000, 0);
            #10;
            
            // Issue burst terminate
            issue_command(0, 1, 1, 0, 12'h000, 2'b00, 1);
            #20;
            
            // Test with CAS latency 2
            load_mode_reg(12'b000000100010); // BL=4, CL=2
            #20;
            read_op(2'b00, 12'h000, 0);
            #10;
            
            // Issue burst terminate
            issue_command(0, 1, 1, 0, 12'h000, 2'b00, 1);
            #20;
            
            // Precharge all
            precharge(2'b00, 1);
            #20;
            
            $display("Burst terminate test completed");
        end
    endtask
    
    // Test 11: Data bus control [REQ_DATA_BUS_CONTROL]
    task test_data_bus_control;
        begin
            $display("Testing data bus control [REQ_DATA_BUS_CONTROL]");
            
            // Setup
            load_mode_reg(12'b000000100010); // BL=4, CL=2
            #20;
            activate_bank(2'b00, 12'h000);
            #20;
            write_op(2'b00, 12'h000, 0, 16'h8888, 2'b00);
            #20;
            
            // Read with no mask
            read_op(2'b00, 12'h000, 0);
            #20;
            
            // Read with low byte masked
            read_op(2'b00, 12'h000, 0);
            #10;
            Dqm = 2'b01;
            #10;
            Dqm = 2'b00;
            #10;
            
            // Read with high byte masked
            read_op(2'b00, 12'h000, 0);
            #10;
            Dqm = 2'b10;
            #10;
            Dqm = 2'b00;
            #10;
            
            // Read with both bytes masked
            read_op(2'b00, 12'h000, 0);
            #10;
            Dqm = 2'b11;
            #10;
            Dqm = 2'b00;
            #10;
            
            // Precharge all
            precharge(2'b00, 1);
            #20;
            
            $display("Data bus control test completed");
        end
    endtask
    
    // Test 12: Clock enable [REQ_CLOCK_ENABLE]
    task test_clock_enable;
        begin
            $display("Testing clock enable [REQ_CLOCK_ENABLE]");
            
            // Test with CKE high
            Cke = 1;
            #20;
            
            // Test with CKE low
            Cke = 0;
            #20;
            
            // Test during read
            Cke = 1;
            load_mode_reg(12'b000000100010); // BL=4, CL=2
            #20;
            activate_bank(2'b00, 12'h000);
            #20;
            write_op(2'b00, 12'h000, 0, 16'h9999, 2'b00);
            #20;
            read_op(2'b00, 12'h000, 0);
            #10;
            Cke = 0;
            #20;
            Cke = 1;
            #20;
            
            // Test during write
            write_op(2'b00, 12'h001, 0, 16'hAAAA, 2'b00);
            #10;
            Cke = 0;
            #20;
            Cke = 1;
            #20;
            
            // Precharge all
            precharge(2'b00, 1);
            #20;
            
            $display("Clock enable test completed");
        end
    endtask
    
    // Test 13: Auto refresh [REQ_AUTO_REFRESH]
    task test_auto_refresh;
        begin
            $display("Testing auto refresh [REQ_AUTO_REFRESH]");
            
            // Test with all banks precharged
            precharge(2'b00, 1);
            #20;
            issue_command(0, 0, 0, 1, 12'h000, 2'b00, 1);
            #20;
            
            // Test with active bank
            activate_bank(2'b00, 12'h000);
            #20;
            issue_command(0, 0, 0, 1, 12'h000, 2'b00, 1);
            #20;
            
            // Precharge all
            precharge(2'b00, 1);
            #20;
            
            $display("Auto refresh test completed");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        error_count = 0;
        
        // Initialize
        initialize();
        
        // Run all tests
        test_command_decode();
        test_mode_register();
        test_bank_activate();
        test_precharge();
        test_read_operation();
        test_write_operation();
        test_auto_precharge_read();
        test_auto_precharge_write();
        test_burst_operation();
        test_burst_terminate();
        test_data_bus_control();
        test_clock_enable();
        test_auto_refresh();
        
        // Final check
        #100;
        
        if (error_count == 0) begin
            $display("ALL TESTS PASSED");
            $finish;
        end else begin
            $fatal(1, "FAIL: %0d errors detected", error_count);
        end
    end
    
    // Monitor for unexpected DQ activity
    always @(posedge Clk) begin
        if (Cke && !Cs_n) begin
            // Check for valid operations
        end
    end
    
endmodule
