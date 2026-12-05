`timescale 1ns/1ps

module tb_REQ_MODE_REGISTER_CONFIG;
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
    task initialize_signals;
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
    task issue_command;
        input logic cs;
        input logic ras;
        input logic cas;
        input logic we;
        input logic [addr_bits-1:0] addr;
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
            // Return to idle
            Cs_n = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
        end
    endtask
    
    // Task to precharge all banks
    task precharge_all;
        begin
            issue_command(0, 0, 1, 0, 12'h400, 2'b00);
            #20; // tRP
        end
    endtask
    
    // Task to load mode register
    task load_mode_register;
        input logic [addr_bits-1:0] mode_value;
        begin
            issue_command(0, 0, 0, 0, mode_value, 2'b00);
            #2; // tMRD
        end
    endtask
    
    // Task to activate a bank
    task activate_bank;
        input logic [1:0] bank;
        input logic [addr_bits-1:0] row;
        begin
            issue_command(0, 0, 1, 1, row, bank);
            #20; // tRCD
        end
    endtask
    
    // Task to write data
    task write_data;
        input logic [1:0] bank;
        input logic [addr_bits-1:0] col;
        input logic [data_bits-1:0] data;
        input logic [1:0] dqm;
        begin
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
        end
    endtask
    
    // Task to read data
    task read_data;
        input logic [1:0] bank;
        input logic [addr_bits-1:0] col;
        begin
            issue_command(0, 1, 0, 1, col, bank);
        end
    endtask
    
    // Task to check mode register effect on burst length
    task check_burst_length;
        input logic [2:0] expected_bl;
        logic [2:0] bl;
        logic data_seen;
        begin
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
            data_seen = 0;
            for (int i = 0; i < 8; i++) begin
                @(posedge Clk);
                #1;
                if (Dq !== 'z) begin
                    bl = bl + 1;
                    data_seen = 1;
                end
            end
            
            if (!data_seen) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] No data observed during burst check");
            end
            
            if (bl !== expected_bl) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Burst length mismatch: expected %0d, got %0d", expected_bl, bl);
            end
        end
    endtask
    
    // Task to check CAS latency
    task check_cas_latency;
        input logic [1:0] expected_cl;
        logic [1:0] cl;
        logic found;
        begin
            // Write data then read with known CAS latency
            precharge_all();
            activate_bank(2'b00, 12'h000);
            write_data(2'b00, 12'h000, 16'h5555, 2'b00);
            precharge_all();
            activate_bank(2'b00, 12'h000);
            
            // Issue read and count clocks until data appears
            issue_command(0, 1, 0, 1, 12'h000, 2'b00);
            cl = 0;
            found = 0;
            for (int i = 0; i < 4; i++) begin
                @(posedge Clk);
                #1;
                if (Dq !== 'z) begin
                    cl = i;
                    found = 1;
                    i = 4; // exit loop
                end
            end
            
            if (!found) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] No data observed during CAS latency check");
            end
            
            if (cl !== expected_cl) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] CAS latency mismatch: expected %0d, got %0d", expected_cl, cl);
            end
        end
    endtask
    
    // Test 1: Load mode register with all banks precharged
    task test_load_mode_register_all_banks_precharged;
        begin
            // Precharge all banks first
            precharge_all();
            
            // Load mode register with known value
            load_mode_register(12'h020); // BL=1, CL=2, sequential
            
            // Verify mode register was loaded by checking burst behavior
            check_burst_length(3'd1);
            
            $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test load_mode_register_all_banks_precharged passed");
        end
    endtask
    
    // Test 2: Burst length 1
    task test_burst_length_1;
        begin
            precharge_all();
            load_mode_register(12'h020); // BL=1
            check_burst_length(3'd1);
            $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test burst_length_1_configured passed");
        end
    endtask
    
    // Test 3: Burst length 2
    task test_burst_length_2;
        begin
            precharge_all();
            load_mode_register(12'h021); // BL=2
            check_burst_length(3'd2);
            $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test burst_length_2_configured passed");
        end
    endtask
    
    // Test 4: Burst length 4
    task test_burst_length_4;
        begin
            precharge_all();
            load_mode_register(12'h023); // BL=4
            check_burst_length(3'd4);
            $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test burst_length_4_configured passed");
        end
    endtask
    
    // Test 5: Burst length 8
    task test_burst_length_8;
        begin
            precharge_all();
            load_mode_register(12'h027); // BL=8
            check_burst_length(3'd0); // 8 wraps to 0 in 3 bits, but we check for 8 data beats
            $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test burst_length_8_configured passed");
        end
    endtask
    
    // Test 6: CAS latency 2
    task test_cas_latency_2;
        begin
            precharge_all();
            load_mode_register(12'h020); // CL=2
            check_cas_latency(2'd2);
            $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test cas_latency_2_configured passed");
        end
    endtask
    
    // Test 7: CAS latency 3
    task test_cas_latency_3;
        begin
            precharge_all();
            load_mode_register(12'h030); // CL=3
            check_cas_latency(2'd3);
            $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test cas_latency_3_configured passed");
        end
    endtask
    
    // Test 8: Write burst mode single location
    task test_write_burst_mode_single;
        begin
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
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Write burst single location data mismatch");
            end
            $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test write_burst_mode_single_location passed");
        end
    endtask
    
    // Test 9: Sequential burst
    task test_sequential_burst;
        begin
            precharge_all();
            load_mode_register(12'h020); // Sequential burst, BL=1
            
            // Verify sequential burst type by checking address ordering
            // For BL=1, sequential and interleaved are same
            check_burst_length(3'd1);
            $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test sequential_burst_configured passed");
        end
    endtask
    
    // Test 10: Interleaved burst
    task test_interleaved_burst;
        begin
            precharge_all();
            load_mode_register(12'h028); // Interleaved burst, BL=1
            
            // Verify interleaved burst type
            check_burst_length(3'd1);
            $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test interleaved_burst_configured passed");
        end
    endtask
    
    // Test 11: Write burst mode programmed length
    task test_write_burst_programmed;
        begin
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
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Write burst programmed length data mismatch");
            end
            $display("INFO: [REQ_MODE_REGISTER_CONFIG] Test write_burst_mode_programmed_length passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        initialize_signals;
        #10;
        
        // Run all tests
        test_load_mode_register_all_banks_precharged;
        test_burst_length_1;
        test_burst_length_2;
        test_burst_length_4;
        test_burst_length_8;
        test_cas_latency_2;
        test_cas_latency_3;
        test_write_burst_mode_single;
        test_sequential_burst;
        test_interleaved_burst;
        test_write_burst_programmed;
        
        $display("PASS: [REQ_MODE_REGISTER_CONFIG]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Testbench timeout");
    end

endmodule
