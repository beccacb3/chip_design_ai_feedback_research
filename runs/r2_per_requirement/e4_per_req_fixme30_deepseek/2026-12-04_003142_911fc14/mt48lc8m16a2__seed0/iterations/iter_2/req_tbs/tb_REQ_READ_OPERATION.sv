`timescale 1ns/1ps

module tb_REQ_READ_OPERATION;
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
    logic [15:0] expected_data;
    logic [15:0] read_data;
    logic [15:0] mem_data [0:3][0:4095][0:511]; // [bank][row][col]
    logic [15:0] dq_drive;
    logic        dq_drive_en;
    int test_count;
    
    // Timing constants (from DUT parameters)
    localparam tRCD = 20;
    localparam tRP  = 20;
    localparam tRAS = 44;
    localparam tRC  = 66;
    localparam tMRD = 20;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Bidirectional DQ control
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
    
    // Task to initialize memory with known data
    task automatic init_memory();
        for (int b = 0; b < 4; b++) begin
            for (int r = 0; r < 4; r++) begin
                for (int c = 0; c < 4; c++) begin
                    mem_data[b][r][c] = $urandom;
                end
            end
        end
    endtask
    
    // Task to precharge all banks
    task automatic precharge_all();
        issue_command(0, 0, 1, 0, 12'h400, 2'b00, 2'b00);
        #(tRP + 1);
    endtask
    
    // Task to load mode register
    task automatic load_mode_reg(input logic [11:0] mode);
        // Ensure all banks are precharged first
        precharge_all();
        #(tRP);
        issue_command(0, 0, 0, 0, mode, 2'b00, 2'b00);
        #(tMRD + 1);
    endtask
    
    // Task to activate a bank
    task automatic activate_bank(input logic [1:0] bank, input logic [11:0] row);
        issue_command(0, 0, 1, 1, row, bank, 2'b00);
        #(tRCD + 1);
    endtask
    
    // Task to write data
    task automatic write_data(input logic [1:0] bank, input logic [11:0] col, input logic [15:0] data);
        issue_command(0, 1, 0, 0, col, bank, 2'b00);
        @(negedge Clk);
        dq_drive = data;
        dq_drive_en = 1;
        @(posedge Clk);
        #1;
        dq_drive_en = 0;
        dq_drive = 16'hZ;
        #(tWRp);
    endtask
    
    // Task to perform read and check
    task automatic check_read(
        input logic [1:0] bank,
        input logic [11:0] col,
        input logic [15:0] expected,
        input string scenario
    );
        logic [15:0] actual;
        #10; // Wait for data to settle
        actual = Dq;
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: Read data mismatch. Expected %h, got %h", scenario, expected, actual);
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        test_count = 0;
        dq_drive = 16'hZ;
        dq_drive_en = 0;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Addr = 12'h0;
        Ba = 2'b00;
        
        init_memory();
        
        // Wait for initial stabilization
        #20;
        
        // Test 1: read_command_cas_latency_3
        begin
            // Load mode register with CAS latency 3
            load_mode_reg(12'h030); // CL=3, BL=1
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write test data
            write_data(2'b00, 12'h000, mem_data[0][0][0]);
            
            // Read with CAS latency 3
            issue_command(0, 1, 0, 1, 12'h000, 2'b00, 2'b00);
            #30; // Wait for CL=3
            check_read(2'b00, 12'h000, mem_data[0][0][0], "read_command_cas_latency_3");
            test_count++;
            
            // Wait for tRAS before precharge
            #(tRAS);
            precharge_all();
            #(tRC);
        end
        
        // Test 2: read_command_cas_latency_2
        begin
            // Load mode register with CAS latency 2
            load_mode_reg(12'h020); // CL=2, BL=1
            
            // Activate bank 1, row 1
            activate_bank(2'b01, 12'h001);
            
            // Write test data
            write_data(2'b01, 12'h001, mem_data[1][1][1]);
            
            // Read with CAS latency 2
            issue_command(0, 1, 0, 1, 12'h001, 2'b01, 2'b00);
            #20; // Wait for CL=2
            check_read(2'b01, 12'h001, mem_data[1][1][1], "read_command_cas_latency_2");
            test_count++;
            
            // Wait for tRAS before precharge
            #(tRAS);
            precharge_all();
            #(tRC);
        end
        
        // Test 3: read_with_auto_precharge
        begin
            // Load mode register with CAS latency 3
            load_mode_reg(12'h030);
            
            // Activate bank 2, row 2
            activate_bank(2'b10, 12'h002);
            
            // Write test data
            write_data(2'b10, 12'h002, mem_data[2][2][2]);
            
            // Read with auto precharge (A10=1)
            issue_command(0, 1, 0, 1, 12'h402, 2'b10, 2'b00);
            #30;
            check_read(2'b10, 12'h002, mem_data[2][2][2], "read_with_auto_precharge");
            test_count++;
            
            #(tRAS + tRP + 1); // Wait for auto precharge
            #(tRC);
        end
        
        // Test 4-7: read_bank0-3
        for (int b = 0; b < 4; b++) begin
            string scenario;
            scenario = $sformatf("read_bank%d", b);
            
            // Load mode register with CAS latency 3
            load_mode_reg(12'h030);
            
            // Activate bank b, row b
            activate_bank(b[1:0], b);
            
            // Write test data
            write_data(b[1:0], b, mem_data[b][b][b]);
            
            // Read
            issue_command(0, 1, 0, 1, b, b[1:0], 2'b00);
            #30;
            check_read(b[1:0], b, mem_data[b][b][b], scenario);
            test_count++;
            
            // Wait for tRAS before precharge
            #(tRAS);
            precharge_all();
            #(tRC);
        end
        
        // Test 8-11: read_transfer_bank0-3
        for (int b = 0; b < 4; b++) begin
            string scenario;
            scenario = $sformatf("read_transfer_bank%d", b);
            
            // Load mode register with CAS latency 3
            load_mode_reg(12'h030);
            
            // Activate bank b, row 3
            activate_bank(b[1:0], 12'h003);
            
            // Write test data
            write_data(b[1:0], 12'h003, mem_data[b][3][3]);
            
            // Read
            issue_command(0, 1, 0, 1, 12'h003, b[1:0], 2'b00);
            #30;
            check_read(b[1:0], 12'h003, mem_data[b][3][3], scenario);
            test_count++;
            
            // Wait for tRAS before precharge
            #(tRAS);
            precharge_all();
            #(tRC);
        end
        
        // Test 12: read_without_auto_precharge
        begin
            // Load mode register with CAS latency 3
            load_mode_reg(12'h030);
            
            // Activate bank 3, row 0
            activate_bank(2'b11, 12'h000);
            
            // Write test data
            write_data(2'b11, 12'h000, mem_data[3][0][0]);
            
            // Read without auto precharge (A10=0)
            issue_command(0, 1, 0, 1, 12'h000, 2'b11, 2'b00);
            #30;
            check_read(2'b11, 12'h000, mem_data[3][0][0], "read_without_auto_precharge");
            test_count++;
            
            // Verify bank still active (can read again)
            issue_command(0, 1, 0, 1, 12'h000, 2'b11, 2'b00);
            #30;
            check_read(2'b11, 12'h000, mem_data[3][0][0], "read_without_auto_precharge_second");
            test_count++;
            
            // Wait for tRAS before precharge
            #(tRAS);
            precharge_all();
            #(tRC);
        end
        
        // Test DQM masking
        begin
            // Load mode register with CAS latency 3
            load_mode_reg(12'h030);
            
            // Activate bank 0, row 1
            activate_bank(2'b00, 12'h001);
            
            // Write test data
            write_data(2'b00, 12'h001, 16'hA5A5);
            
            // Read with DQM masking low byte
            issue_command(0, 1, 0, 1, 12'h001, 2'b00, 2'b01);
            #30;
            // Low byte should be masked (high-Z), high byte should be valid
            if (Dq[15:8] !== 8'hA5) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM masking: High byte mismatch. Expected A5, got %h", Dq[15:8]);
            end
            test_count++;
            
            // Wait for tRAS before precharge
            #(tRAS);
            precharge_all();
            #(tRC);
        end
        
        // All tests passed
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_READ_OPERATION] Testbench timeout");
    end

endmodule
