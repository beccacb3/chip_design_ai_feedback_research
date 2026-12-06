`timescale 1ns/1ps

// ===== Requirement Group: REQ_MEMORY_ADDRESS_RECEPTION =====
// Testbench for REQ_MEMORY_ADDRESS_RECEPTION
// Verifies memory address reception behavior in write operations
module tb_REQ_MEMORY_ADDRESS_RECEPTION;
    reg __req_done = 1'b0;

  // DUT parameters
  localparam I2C_ADR = 7'b001_0000;
  
  // Testbench signals
  reg scl;
  wire sda;
  
  // Pull-up control for sda
  reg sda_drive_en;
  reg sda_drive_val;
  assign sda = sda_drive_en ? sda_drive_val : 1'bz;
  
  // DUT instantiation
  i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
    .scl(scl),
    .sda(sda)
  );
  
  // Clock generation
  localparam CLK_PERIOD = 100;
  localparam CLK_HALF = CLK_PERIOD / 2;
  
  // Test control
  integer test_num;
  integer i;
  reg [7:0] expected_mem [0:15];
  reg [7:0] mem_addr_sent;
  reg [7:0] data_sent;
  reg ack_received;
  
  // Initialize
  initial begin
    scl = 1;
    sda_drive_en = 1;
    sda_drive_val = 1;
    test_num = 0;
    
    for (i = 0; i < 16; i = i + 1) begin
      expected_mem[i] = 8'h00;
    end
    
    #(CLK_PERIOD * 2);
    
    test_implemented_memory_address();
    test_out_of_range_address();
    test_rejected_address();
    
    $display("ALL TESTS PASSED");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Task: Generate start condition
  task automatic gen_start;
    begin
      scl = 1;
      sda_drive_val = 1;
      #(CLK_HALF);
      sda_drive_val = 0;
      #(CLK_HALF);
      scl = 0;
      #(CLK_HALF);
    end
  endtask
  
  // Task: Generate stop condition
  task automatic gen_stop;
    begin
      scl = 0;
      sda_drive_val = 0;
      #(CLK_HALF);
      scl = 1;
      #(CLK_HALF);
      sda_drive_val = 1;
      #(CLK_HALF);
    end
  endtask
  
  // Task: Send a byte on SDA (MSB first) and sample ACK
  task automatic send_byte(input [7:0] data, output reg ack_val);
    integer bit_idx;
    begin
      ack_val = 0;
      for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
        sda_drive_val = data[bit_idx];
        #(CLK_HALF);
        scl = 1;
        #(CLK_HALF);
        scl = 0;
        #(CLK_HALF);
      end
      
      sda_drive_en = 0;
      #(CLK_HALF);
      scl = 1;
      #(CLK_HALF / 2);
      ack_val = (sda === 1'b0) ? 1'b0 : 1'b1;
      #(CLK_HALF / 2);
      scl = 0;
      #(CLK_HALF);
      sda_drive_en = 1;
      sda_drive_val = 0;
    end
  endtask
  
  // Task: Send I2C address + R/W bit
  task automatic send_address(input [6:0] addr, input rw, output reg ack_val);
    reg [7:0] addr_byte;
    begin
      addr_byte = {addr, rw};
      send_byte(addr_byte, ack_val);
    end
  endtask
  
  // Task: Send memory address byte
  task automatic send_mem_address(input [7:0] mem_addr, output reg ack_val);
    begin
      send_byte(mem_addr, ack_val);
    end
  endtask
  
  // Task: Send data byte
  task automatic send_data_byte(input [7:0] data, output reg ack_val);
    begin
      send_byte(data, ack_val);
    end
  endtask
  
  // Test 1: Implemented memory address (0-15)
  task automatic test_implemented_memory_address;
    reg [7:0] mem_addr;
    reg [7:0] write_data;
    reg addr_ack;
    reg mem_ack;
    reg data_ack;
    integer addr_idx;
    
    begin
      test_num = test_num + 1;
      $display("TEST %0d: Implemented memory addresses (0-15)", test_num);
      
      for (addr_idx = 0; addr_idx < 16; addr_idx = addr_idx + 1) begin
        mem_addr = addr_idx[7:0];
        write_data = 8'hA0 + addr_idx[7:0];
        
        gen_start();
        
        send_address(I2C_ADR, 1'b0, addr_ack);
        if (addr_ack !== 1'b0) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Device did not ACK its own address in test_implemented_memory_address"); end
        end
        
        send_mem_address(mem_addr, mem_ack);
        if (mem_ack !== 1'b0) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address 0x%02h (decimal %0d) was not acknowledged but is within valid range 0-15", mem_addr, mem_addr); end
        end
        
        send_data_byte(write_data, data_ack);
        if (data_ack !== 1'b0) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Data byte not acknowledged for address 0x%02h", mem_addr); end
        end
        
        gen_stop();
        
        expected_mem[addr_idx] = write_data;
        
        $display("  Address 0x%02h acknowledged and data 0x%02h written successfully", mem_addr, write_data);
      end
      
      $display("TEST %0d PASSED: All implemented memory addresses (0-15) acknowledged", test_num);
    end
  endtask
  
  // Test 2: Out-of-range address (16-255) - should NOT be acknowledged
  task automatic test_out_of_range_address;
    reg [7:0] mem_addr;
    reg addr_ack;
    reg mem_ack;
    integer addr_idx;
    
    begin
      test_num = test_num + 1;
      $display("TEST %0d: Out-of-range memory addresses (16-255) should not be acknowledged", test_num);
      
      for (addr_idx = 16; addr_idx < 256; addr_idx = addr_idx + 1) begin
        mem_addr = addr_idx[7:0];
        
        gen_start();
        
        send_address(I2C_ADR, 1'b0, addr_ack);
        if (addr_ack !== 1'b0) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Device did not ACK its own address in test_out_of_range_address"); end
        end
        
        send_mem_address(mem_addr, mem_ack);
        if (mem_ack !== 1'b1) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Out-of-range memory address 0x%02h (decimal %0d) was acknowledged but should have been rejected", mem_addr, mem_addr); end
        end
        
        gen_stop();
      end
      
      $display("TEST %0d PASSED: All out-of-range memory addresses (16-255) correctly rejected", test_num);
    end
  endtask
  
  // Test 3: Rejected address - verify state machine returns to idle
  task automatic test_rejected_address;
    reg [7:0] mem_addr;
    reg addr_ack;
    reg mem_ack;
    reg addr_ack2;
    reg mem_ack2;
    reg data_ack;
    reg [7:0] write_data;
    
    begin
      test_num = test_num + 1;
      $display("TEST %0d: Rejected address - verify recovery and subsequent transaction", test_num);
      
      mem_addr = 8'hFF;
      
      gen_start();
      send_address(I2C_ADR, 1'b0, addr_ack);
      if (addr_ack !== 1'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Device did not ACK its own address in test_rejected_address (first transaction)"); end
      end
      
      send_mem_address(mem_addr, mem_ack);
      if (mem_ack !== 1'b1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Out-of-range address 0x%02h was acknowledged but should have been rejected", mem_addr); end
      end
      
      gen_stop();
      
      #(CLK_PERIOD * 2);
      
      mem_addr = 8'h05;
      write_data = 8'h5A;
      
      gen_start();
      send_address(I2C_ADR, 1'b0, addr_ack2);
      if (addr_ack2 !== 1'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Device did not ACK its own address in test_rejected_address (second transaction)"); end
      end
      
      send_mem_address(mem_addr, mem_ack2);
      if (mem_ack2 !== 1'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Valid memory address 0x%02h was not acknowledged after a rejected address - state machine may not have recovered", mem_addr); end
      end
      
      send_data_byte(write_data, data_ack);
      if (data_ack !== 1'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Data byte not acknowledged in recovery transaction"); end
      end
      
      gen_stop();
      
      expected_mem[5] = write_data;
      
      $display("TEST %0d PASSED: State machine correctly recovered after rejected address", test_num);
    end
  endtask
  
endmodule

// ===== Requirement Group: REQ_SDA_OUTPUT_CONTROL =====
module tb_REQ_SDA_OUTPUT_CONTROL;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal registers for driving SDA from testbench side
    reg sda_drive_en;
    reg sda_drive_val;

    // Pull-up model: weak pull-up to 1
    pullup(sda);

    // SDA driver from testbench
    assign sda = sda_drive_en ? sda_drive_val : 1'bz;

    // Instantiate DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Internal DUT signals for monitoring (via hierarchical paths)
    wire dut_sda_o;
    wire [2:0] dut_state;
    wire [7:0] dut_sr;
    wire [2:0] dut_bit_cnt;
    wire dut_acc_done;
    wire dut_my_adr;
    wire dut_rw;

    assign dut_sda_o   = dut.sda_o;
    assign dut_state   = dut.state;
    assign dut_sr      = dut.sr;
    assign dut_bit_cnt = dut.bit_cnt;
    assign dut_acc_done = dut.acc_done;
    assign dut_my_adr  = dut.my_adr;
    assign dut_rw      = dut.rw;

    // Clock generation
    localparam CLK_PERIOD = 100;
    integer i;

    // Task: Generate a start condition
    task automatic gen_start;
        begin
            sda_drive_en = 1;
            sda_drive_val = 1;
            scl = 1;
            #(CLK_PERIOD);
            sda_drive_val = 0;
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/2);
            sda_drive_en = 0;
        end
    endtask

    // Task: Generate a stop condition
    task automatic gen_stop;
        begin
            sda_drive_en = 1;
            sda_drive_val = 0;
            scl = 0;
            #(CLK_PERIOD/2);
            scl = 1;
            #(CLK_PERIOD/2);
            sda_drive_val = 1;
            #(CLK_PERIOD);
            sda_drive_en = 0;
            scl = 0;
        end
    endtask

    // Task: Send a byte (8 bits) and optionally check ACK
    task automatic send_byte(input [7:0] data, output reg ack);
        integer j;
        begin
            sda_drive_en = 1;
            for (j = 7; j >= 0; j = j - 1) begin
                sda_drive_val = data[j];
                #(CLK_PERIOD/4);
                scl = 1;
                #(CLK_PERIOD/2);
                scl = 0;
                #(CLK_PERIOD/4);
            end
            // Release SDA for ACK bit
            sda_drive_en = 0;
            #(CLK_PERIOD/4);
            scl = 1;
            #(CLK_PERIOD/4);
            ack = sda;
            #(CLK_PERIOD/4);
            scl = 0;
            #(CLK_PERIOD/4);
        end
    endtask

    // Task: Receive a byte (8 bits) and send ACK
    task automatic recv_byte(input reg send_ack, output reg [7:0] data);
        integer j;
        begin
            sda_drive_en = 0;
            for (j = 7; j >= 0; j = j - 1) begin
                #(CLK_PERIOD/4);
                scl = 1;
                #(CLK_PERIOD/4);
                data[j] = sda;
                #(CLK_PERIOD/4);
                scl = 0;
                #(CLK_PERIOD/4);
            end
            // Send ACK bit
            sda_drive_en = 1;
            sda_drive_val = send_ack ? 1'b0 : 1'b1;
            #(CLK_PERIOD/4);
            scl = 1;
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/4);
            sda_drive_en = 0;
        end
    endtask

    // Task: Perform a complete write transaction to set up memory
    task automatic do_write(input [7:0] mem_addr, input [7:0] write_data);
        reg ack;
        begin
            gen_start();
            send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address write during setup"); end
            end
            send_byte(mem_addr, ack);
            if (ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on memory address during setup"); end
            end
            send_byte(write_data, ack);
            if (ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on data during setup"); end
            end
            gen_stop();
        end
    endtask

    // ============================================
    // Test: sda_driven_low
    // Verify SDA is driven low when sda_o is 0
    // ============================================
    task automatic test_sda_driven_low;
        reg ack;
        reg [7:0] addr_byte;
        integer bit_idx;
        begin
            $display("TEST: sda_driven_low - Checking SDA driven low during ACK and data transmission");

            // Initialize memory with known value
            do_write(8'h00, 8'hAA);

            // Test 1: ACK after address match (write transaction)
            gen_start();
            send_byte({I2C_ADR, 1'b0}, ack);
            send_byte(8'h00, ack);
            send_byte(8'h55, ack);
            gen_stop();

            // Test 2: ACK after memory address - monitor sda_o during ACK
            gen_start();
            send_byte({I2C_ADR, 1'b0}, ack);
            // Send memory address byte manually to observe sda_o during ACK
            sda_drive_en = 1;
            addr_byte = 8'h01;
            for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                sda_drive_val = addr_byte[bit_idx];
                #(CLK_PERIOD/4);
                scl = 1;
                #(CLK_PERIOD/2);
                scl = 0;
                #(CLK_PERIOD/4);
            end
            // Release SDA for ACK
            sda_drive_en = 0;
            #(CLK_PERIOD/4);
            scl = 1;
            // Wait for DUT internal delays to settle
            #5;
            if (dut_sda_o !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o not 0 during memory address ACK"); end
            end
            if (sda !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not driven low during memory address ACK"); end
            end
            #(CLK_PERIOD/2 - 5);
            scl = 0;
            #(CLK_PERIOD/4);
            // Complete transaction
            send_byte(8'h55, ack);
            gen_stop();

            // Test 3: Data transmission during read (sda_o = 0 for data bits)
            do_write(8'h02, 8'h5A);
            gen_start();
            send_byte({I2C_ADR, 1'b0}, ack);
            send_byte(8'h02, ack);
            gen_start();
            send_byte({I2C_ADR, 1'b1}, ack);
            // DUT will send data byte 0x5A (01011010)
            sda_drive_en = 0;
            for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                #(CLK_PERIOD/4);
                scl = 1;
                // Wait for DUT internal delays to settle
                #5;
                // Check sda_o matches expected data bit
                case (bit_idx)
                    7: if (dut_sda_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 7"); end
                    6: if (dut_sda_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 6"); end
                    5: if (dut_sda_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 5"); end
                    4: if (dut_sda_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 4"); end
                    3: if (dut_sda_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 3"); end
                    2: if (dut_sda_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 2"); end
                    1: if (dut_sda_o !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 1"); end
                    0: if (dut_sda_o !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 0"); end
                endcase
                // When sda_o is 0, SDA must be low
                if (dut_sda_o === 1'b0 && sda !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not low when sda_o=0 during data bit %0d", bit_idx); end
                end
                #(CLK_PERIOD/2 - 5);
                scl = 0;
                #(CLK_PERIOD/4);
            end
            // Send NACK
            sda_drive_en = 1;
            sda_drive_val = 1'b1;
            #(CLK_PERIOD/4);
            scl = 1;
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/4);
            sda_drive_en = 0;
            gen_stop();

            $display("PASS: sda_driven_low");
        end
    endtask

    // ============================================
    // Test: sda_released
    // Verify SDA is released (high-impedance) when sda_o is 1
    // ============================================
    task automatic test_sda_released;
        reg ack;
        reg [7:0] addr_byte;
        integer bit_idx;
        begin
            $display("TEST: sda_released - Checking SDA released when sda_o is 1");

            // Test 1: After ACK, sda_o should return to 1 (release)
            gen_start();
            send_byte({I2C_ADR, 1'b0}, ack);
            // After ACK, DUT should release SDA (sda_o = 1)
            #(CLK_PERIOD/2);
            #5;
            if (dut_sda_o !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o not 1 after address ACK (should release SDA)"); end
            end
            if (sda !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not high after release (pull-up)"); end
            end
            send_byte(8'h00, ack);
            send_byte(8'h55, ack);
            gen_stop();

            // Test 2: During idle state, sda_o should be 1 (released)
            #(CLK_PERIOD*2);
            #5;
            if (dut_sda_o !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o not 1 in idle state"); end
            end
            if (sda !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not high in idle state"); end
            end

            // Test 3: After stop condition, sda_o should be 1
            gen_start();
            send_byte({I2C_ADR, 1'b0}, ack);
            send_byte(8'h00, ack);
            send_byte(8'h55, ack);
            gen_stop();
            #(CLK_PERIOD/2);
            #5;
            if (dut_sda_o !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o not 1 after stop condition"); end
            end
            if (sda !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not high after stop condition"); end
            end

            // Test 4: During data bits where sda_o=1, SDA should be high
            do_write(8'h03, 8'hF0);
            gen_start();
            send_byte({I2C_ADR, 1'b0}, ack);
            send_byte(8'h03, ack);
            gen_start();
            send_byte({I2C_ADR, 1'b1}, ack);
            // DUT will send 0xF0
            sda_drive_en = 0;
            for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                #(CLK_PERIOD/4);
                scl = 1;
                #5;
                if (dut_sda_o === 1'b1 && sda !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not high when sda_o=1 during data bit %0d", bit_idx); end
                end
                #(CLK_PERIOD/2 - 5);
                scl = 0;
                #(CLK_PERIOD/4);
            end
            // Send NACK
            sda_drive_en = 1;
            sda_drive_val = 1'b1;
            #(CLK_PERIOD/4);
            scl = 1;
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/4);
            sda_drive_en = 0;
            gen_stop();

            // Test 5: During address reception, sda_o should be 1 (not driving)
            gen_start();
            sda_drive_en = 1;
            addr_byte = {I2C_ADR, 1'b0};
            for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                sda_drive_val = addr_byte[bit_idx];
                #(CLK_PERIOD/4);
                scl = 1;
                #5;
                if (dut_sda_o !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o not 1 during address reception (should not drive)"); end
                end
                #(CLK_PERIOD/2 - 5);
                scl = 0;
                #(CLK_PERIOD/4);
            end
            // Release for ACK
            sda_drive_en = 0;
            #(CLK_PERIOD/4);
            scl = 1;
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/4);
            send_byte(8'h00, ack);
            send_byte(8'h55, ack);
            gen_stop();

            $display("PASS: sda_released");
        end
    endtask

    // ============================================
    // Main test sequence
    // ============================================
    initial begin
        // Initialize signals
        scl = 0;
        sda_drive_en = 0;
        sda_drive_val = 0;

        // Wait for initial stabilization
        #(CLK_PERIOD*2);

        // Run tests
        test_sda_driven_low();
        test_sda_released();

        // All tests passed
        $display("PASS: [REQ_SDA_OUTPUT_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module i2c_slave_model_combined_tb;
    tb_REQ_MEMORY_ADDRESS_RECEPTION u_REQ_MEMORY_ADDRESS_RECEPTION();
    tb_REQ_SDA_OUTPUT_CONTROL u_REQ_SDA_OUTPUT_CONTROL();

    initial begin
        wait (u_REQ_MEMORY_ADDRESS_RECEPTION.__req_done && u_REQ_SDA_OUTPUT_CONTROL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
