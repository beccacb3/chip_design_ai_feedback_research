`timescale 1ns / 1ps

module tb_REQ_GMA_ACK_STATE;

  // DUT parameters
  localparam I2C_ADR = 7'b001_0000;

  // DUT state encoding (from specification)
  localparam idle        = 3'b000;
  localparam slave_ack   = 3'b001;
  localparam get_mem_adr = 3'b010;
  localparam gma_ack     = 3'b011;
  localparam data        = 3'b100;
  localparam data_ack    = 3'b101;

  // Testbench signals
  reg        scl;
  wire       sda;
  reg        sda_drive;
  reg        sda_drive_en;
  wire       sda_in;

  // Pull-up modeling
  assign sda = sda_drive_en ? sda_drive : 1'bz;
  assign sda_in = sda;

  // DUT instantiation
  i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
    .scl(scl),
    .sda(sda)
  );

  // Clock generation
  localparam CLK_HALF = 500; // 1 MHz I2C clock
  localparam T_HOLD   = 100; // Data hold time after SCL falling

  // Internal state tracking
  integer test_num;
  reg [7:0] expected_mem [0:3]; // Expected memory contents

  // Task: Generate start condition
  task automatic gen_start();
    begin
      sda_drive_en = 1;
      sda_drive = 1;
      scl = 1;
      #(CLK_HALF);
      sda_drive = 0; // SDA falls while SCL high -> START
      #(CLK_HALF);
      scl = 0;
      #(T_HOLD);
    end
  endtask

  // Task: Generate stop condition
  task automatic gen_stop();
    begin
      sda_drive_en = 1;
      sda_drive = 0;
      scl = 0;
      #(CLK_HALF);
      scl = 1;
      #(CLK_HALF);
      sda_drive = 1; // SDA rises while SCL high -> STOP
      #(CLK_HALF);
      sda_drive_en = 0;
      scl = 0;
    end
  endtask

  // Task: Send a byte (8 bits) on SDA, MSB first
  task automatic send_byte(input [7:0] data);
    integer i;
    begin
      sda_drive_en = 1;
      for (i = 7; i >= 0; i = i - 1) begin
        sda_drive = data[i];
        #(CLK_HALF);
        scl = 1;
        #(CLK_HALF);
        scl = 0;
        #(T_HOLD);
      end
    end
  endtask

  // Task: Read a byte from SDA (slave transmitting), MSB first
  task automatic read_byte(output reg [7:0] data);
    integer i;
    begin
      sda_drive_en = 0; // Release SDA
      data = 0;
      for (i = 7; i >= 0; i = i - 1) begin
        #(CLK_HALF - 10); // Sample before rising edge
        scl = 1;
        data[i] = sda_in;
        #(CLK_HALF);
        scl = 0;
        #(T_HOLD);
      end
    end
  endtask

  // Task: Send ACK (master pulls SDA low for one clock)
  task automatic send_ack();
    begin
      sda_drive_en = 1;
      sda_drive = 0;
      #(CLK_HALF);
      scl = 1;
      #(CLK_HALF);
      scl = 0;
      #(T_HOLD);
      sda_drive_en = 0;
    end
  endtask

  // Task: Send NACK (master leaves SDA high for one clock)
  task automatic send_nack();
    begin
      sda_drive_en = 1;
      sda_drive = 1;
      #(CLK_HALF);
      scl = 1;
      #(CLK_HALF);
      scl = 0;
      #(T_HOLD);
      sda_drive_en = 0;
    end
  endtask

  // Task: Check ACK from slave (slave pulls SDA low on 9th bit)
  // Returns after the ACK clock pulse is complete (SCL low)
  task automatic check_ack();
    begin
      sda_drive_en = 0; // Release SDA
      #(CLK_HALF - 10);
      scl = 1;
      #(10); // Wait for slave to drive
      if (sda_in !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Expected ACK (SDA=0) but got SDA=%b", sda_in);
      end
      #(CLK_HALF - 10);
      scl = 0;
      #(T_HOLD);
    end
  endtask

  // Task: Perform a complete write transaction up through the memory address ACK.
  // After this task, the DUT has transitioned to DATA state (during the ACK bit).
  task automatic write_addr_phase(input [7:0] mem_addr);
    begin
      // Start condition
      gen_start();

      // Send slave address + write bit (0)
      send_byte({I2C_ADR, 1'b0});

      // Check slave ACK (DUT goes to get_mem_adr state)
      check_ack();

      // Send memory address
      send_byte(mem_addr);

      // Check slave ACK for memory address.
      // During this ACK clock pulse, the DUT transitions from gma_ack to data state.
      check_ack();

      // After check_ack returns, SCL is low and DUT is in data state.
    end
  endtask

  // Task: Verify DUT internal state via hierarchical path
  task automatic check_state(input [2:0] expected_state, input string msg);
    begin
      // Wait a bit for state to settle
      #(10);
      if (dut.state !== expected_state) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s - Expected state=%0d but got state=%0d",
               msg, expected_state, dut.state);
      end
    end
  endtask

  // Task: Verify bit counter value
  task automatic check_bit_cnt(input [2:0] expected_cnt, input string msg);
    begin
      if (dut.bit_cnt !== expected_cnt) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s - Expected bit_cnt=%0d but got bit_cnt=%0d",
               msg, expected_cnt, dut.bit_cnt);
      end
    end
  endtask

  // Task: Verify memory address register
  task automatic check_mem_adr(input [7:0] expected_val, input string msg);
    begin
      if (dut.mem_adr !== expected_val) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s - Expected mem_adr=0x%h but got mem_adr=0x%h",
               msg, expected_val, dut.mem_adr);
      end
    end
  endtask

  // Task: Verify rw bit
  task automatic check_rw(input expected_val, input string msg);
    begin
      if (dut.rw !== expected_val) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s - Expected rw=%b but got rw=%b",
               msg, expected_val, dut.rw);
      end
    end
  endtask

  // Task: Send one data byte and check ACK (for write continuation)
  task automatic write_data_byte(input [7:0] data_byte);
    begin
      send_byte(data_byte);
      check_ack();
    end
  endtask

  // Task: Check state is gma_ack BEFORE the memory address ACK clock pulse.
  // Call this after sending the 8 memory address bits but before the ACK bit.
  task automatic check_gma_ack_before_ack();
    begin
      // At this point, 8 bits of memory address have been sent.
      // SCL is low after the 8th bit. DUT should be in gma_ack state.
      #(10);
      if (dut.state !== gma_ack) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Before memory address ACK, expected gma_ack state but got state=%0d", dut.state);
      end
    end
  endtask

  // Task: Check state transitions to data DURING the memory address ACK clock pulse.
  // Call this with SCL high during the ACK bit.
  task automatic check_data_during_ack();
    begin
      // SCL is high during the ACK bit. DUT should have transitioned to data state.
      #(10);
      if (dut.state !== data) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] During memory address ACK, expected data state but got state=%0d", dut.state);
      end
    end
  endtask

  // Task: Send memory address and check state transitions around the ACK.
  // This provides fine-grained checking of the gma_ack -> data transition.
  task automatic write_addr_phase_detailed(input [7:0] mem_addr);
    begin
      // Start condition
      gen_start();

      // Send slave address + write bit (0)
      send_byte({I2C_ADR, 1'b0});

      // Check slave ACK
      check_ack();

      // Send memory address (8 bits)
      send_byte(mem_addr);

      // Now SCL is low after the 8th bit. DUT should be in gma_ack state.
      check_gma_ack_before_ack();

      // Verify mem_adr is loaded
      check_mem_adr(mem_addr, "Memory address should be loaded in gma_ack");

      // Verify rw bit is 0 (write)
      check_rw(1'b0, "RW bit should be 0 for write");

      // Now perform the ACK bit manually to observe the transition
      sda_drive_en = 0; // Release SDA
      #(CLK_HALF - 10);
      scl = 1;
      // SCL is now high. DUT should transition to data state and drive SDA low for ACK.
      #(10);
      if (sda_in !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Expected ACK (SDA=0) during memory address ACK but got SDA=%b", sda_in);
      end
      // Check that state has transitioned to data
      check_data_during_ack();
      #(CLK_HALF - 10);
      scl = 0;
      #(T_HOLD);
    end
  endtask

  // Initialize
  initial begin
    scl = 0;
    sda_drive_en = 0;
    sda_drive = 1;
    test_num = 0;

    // Initialize expected memory
    expected_mem[0] = 8'h00;
    expected_mem[1] = 8'h00;
    expected_mem[2] = 8'h00;
    expected_mem[3] = 8'h00;

    // Wait for initial stabilization
    #100;

    // ============================================
    // TEST 1: GMA_ACK to DATA transition for WRITE (detailed timing check)
    // ============================================
    test_num = 1;
    $display("TEST %0d: GMA_ACK to DATA transition for WRITE operation (detailed)", test_num);

    // Perform address phase with detailed state checking around the ACK
    write_addr_phase_detailed(8'h02);

    // After the detailed address phase, DUT is in data state, SCL is low.
    check_state(data, "After memory address ACK complete, should be in data state");

    // Send first data byte (0xAA)
    send_byte(8'hAA);

    // After sending 8 bits, DUT should still be in data state
    check_state(data, "After receiving first data byte bits, should be in data state");

    // Check ACK from slave for data byte
    check_ack();

    // After ACK, should transition to data_ack state
    check_state(data_ack, "After data ACK, should be in data_ack state");

    // Send stop to end transaction
    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 2: Verify bit counter reload during GMA_ACK to DATA transition
    // ============================================
    test_num = 2;
    $display("TEST %0d: Verify bit counter reload during GMA_ACK to DATA transition", test_num);

    // Perform write address phase
    write_addr_phase(8'h03);

    // DUT is now in data state. The bit counter should have been reloaded to 0
    // during the transition from gma_ack to data.
    // After the transition, bit_cnt should be 0 (reloaded) and ready to count.

    // Send first bit (MSB) of data byte 0xCC (MSB=1)
    sda_drive_en = 1;
    sda_drive = 1; // MSB = 1
    #(CLK_HALF);
    scl = 1;
    #(10); // Wait for DUT to sample

    // After first rising edge in data state, bit_cnt should be 1 (incremented from 0)
    if (dut.bit_cnt !== 3'd1) begin
      $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] After first data bit, expected bit_cnt=1 but got bit_cnt=%0d", dut.bit_cnt);
    end

    #(CLK_HALF - 10);
    scl = 0;
    #(T_HOLD);

    // Send second bit (bit 6 = 1)
    sda_drive = 1;
    #(CLK_HALF);
    scl = 1;
    #(10);
    if (dut.bit_cnt !== 3'd2) begin
      $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] After second data bit, expected bit_cnt=2 but got bit_cnt=%0d", dut.bit_cnt);
    end
    #(CLK_HALF - 10);
    scl = 0;
    #(T_HOLD);

    // Complete remaining 6 bits of 0xCC
    sda_drive = 0; #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD); // bit 5
    sda_drive = 0; #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD); // bit 4
    sda_drive = 1; #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD); // bit 3
    sda_drive = 1; #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD); // bit 2
    sda_drive = 0; #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD); // bit 1
    sda_drive = 0; #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD); // bit 0

    // Check ACK
    check_ack();

    // After ACK, should be in data_ack state
    check_state(data_ack, "After data byte ACK, should be in data_ack state");

    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 3: Multiple byte write - verify GMA_ACK to DATA transition
    // ============================================
    test_num = 3;
    $display("TEST %0d: Multiple byte write - GMA_ACK to DATA transition", test_num);

    // Write to address 0x00
    write_addr_phase(8'h00);

    // DUT is now in data state
    check_state(data, "After memory address ACK, should be in data state");

    // Send multiple data bytes
    write_data_byte(8'h11);
    expected_mem[0] = 8'h11;

    // After first data byte ACK, should be in data_ack state
    check_state(data_ack, "After first data byte ACK, should be in data_ack");

    // Send second data byte
    write_data_byte(8'h22);
    expected_mem[1] = 8'h22;

    check_state(data_ack, "After second data byte ACK, should be in data_ack");

    // Send third data byte
    write_data_byte(8'h33);
    expected_mem[2] = 8'h33;

    check_state(data_ack, "After third data byte ACK, should be in data_ack");

    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 4: GMA_ACK with different memory addresses
    // ============================================
    test_num = 4;
    $display("TEST %0d: GMA_ACK with different memory addresses", test_num);

    // Test with address 0x00
    write_addr_phase(8'h00);
    check_state(data, "After GMA_ACK with mem_adr=0x00, should be in data state");
    check_mem_adr(8'h00, "mem_adr should be 0x00");
    write_data_byte(8'hAA);
    expected_mem[0] = 8'hAA;
    gen_stop();

    // Test with address 0x01
    write_addr_phase(8'h01);
    check_state(data, "After GMA_ACK with mem_adr=0x01, should be in data state");
    check_mem_adr(8'h01, "mem_adr should be 0x01");
    write_data_byte(8'hBB);
    expected_mem[1] = 8'hBB;
    gen_stop();

    // Test with address 0x02
    write_addr_phase(8'h02);
    check_state(data, "After GMA_ACK with mem_adr=0x02, should be in data state");
    check_mem_adr(8'h02, "mem_adr should be 0x02");
    write_data_byte(8'hCC);
    expected_mem[2] = 8'hCC;
    gen_stop();

    // Test with address 0x03
    write_addr_phase(8'h03);
    check_state(data, "After GMA_ACK with mem_adr=0x03, should be in data state");
    check_mem_adr(8'h03, "mem_adr should be 0x03");
    write_data_byte(8'hDD);
    expected_mem[3] = 8'hDD;
    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 5: GMA_ACK to DATA transition interrupted by STOP
    // ============================================
    test_num = 5;
    $display("TEST %0d: GMA_ACK to DATA transition interrupted by STOP", test_num);

    // Start write to address 0x00, but stop before completing the ACK
    gen_start();
    send_byte({I2C_ADR, 1'b0});
    check_ack();
    send_byte(8'h00);

    // Now SCL is low after 8th bit. DUT is in gma_ack state.
    check_gma_ack_before_ack();

    // Send STOP instead of ACK clock
    gen_stop();

    // Should return to idle
    check_state(idle, "After STOP from gma_ack, should return to idle");

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 6: GMA_ACK to DATA transition with repeated start
    // ============================================
    test_num = 6;
    $display("TEST %0d: GMA_ACK to DATA transition with repeated START", test_num);

    // Start write to address 0x00
    gen_start();
    send_byte({I2C_ADR, 1'b0});
    check_ack();
    send_byte(8'h00);

    // Now SCL is low after 8th bit. DUT is in gma_ack state.
    check_gma_ack_before_ack();

    // Send repeated START
    gen_start();

    // Should go to idle and then process new address
    check_state(idle, "After repeated START from gma_ack, should go to idle");

    // Send new address
    send_byte({I2C_ADR, 1'b0});
    check_ack();

    // Should be in slave_ack state (or get_mem_adr depending on implementation)
    // The spec says after address ACK it goes to get_mem_adr for write
    check_state(get_mem_adr, "After address ACK following repeated start, should be in get_mem_adr");

    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 7: Verify memory contents after write through GMA_ACK->DATA
    // ============================================
    test_num = 7;
    $display("TEST %0d: Verify memory contents after write through GMA_ACK->DATA", test_num);

    // Write known pattern to all addresses
    write_addr_phase(8'h00);
    write_data_byte(8'hDE);
    expected_mem[0] = 8'hDE;
    gen_stop();

    write_addr_phase(8'h01);
    write_data_byte(8'hAD);
    expected_mem[1] = 8'hAD;
    gen_stop();

    write_addr_phase(8'h02);
    write_data_byte(8'hBE);
    expected_mem[2] = 8'hBE;
    gen_stop();

    write_addr_phase(8'h03);
    write_data_byte(8'hEF);
    expected_mem[3] = 8'hEF;
    gen_stop();

    // Now read back and verify using repeated start (write addr, then read)
    // Read from address 0x00
    gen_start();
    send_byte({I2C_ADR, 1'b0});
    check_ack();
    send_byte(8'h00);
    check_ack(); // This ACK transitions to data state
    gen_start(); // Repeated start
    send_byte({I2C_ADR, 1'b1});
    check_ack();
    begin
      reg [7:0] rd;
      read_byte(rd);
      if (rd !== expected_mem[0]) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory[0] readback mismatch: expected 0x%h, got 0x%h",
               expected_mem[0], rd);
      end
    end
    send_nack();
    gen_stop();

    // Read address 0x01
    gen_start();
    send_byte({I2C_ADR, 1'b0});
    check_ack();
    send_byte(8'h01);
    check_ack();
    gen_start();
    send_byte({I2C_ADR, 1'b1});
    check_ack();
    begin
      reg [7:0] rd;
      read_byte(rd);
      if (rd !== expected_mem[1]) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory[1] readback mismatch: expected 0x%h, got 0x%h",
               expected_mem[1], rd);
      end
    end
    send_nack();
    gen_stop();

    // Read address 0x02
    gen_start();
    send_byte({I2C_ADR, 1'b0});
    check_ack();
    send_byte(8'h02);
    check_ack();
    gen_start();
    send_byte({I2C_ADR, 1'b1});
    check_ack();
    begin
      reg [7:0] rd;
      read_byte(rd);
      if (rd !== expected_mem[2]) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory[2] readback mismatch: expected 0x%h, got 0x%h",
               expected_mem[2], rd);
      end
    end
    send_nack();
    gen_stop();

    // Read address 0x03
    gen_start();
    send_byte({I2C_ADR, 1'b0});
    check_ack();
    send_byte(8'h03);
    check_ack();
    gen_start();
    send_byte({I2C_ADR, 1'b1});
    check_ack();
    begin
      reg [7:0] rd;
      read_byte(rd);
      if (rd !== expected_mem[3]) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory[3] readback mismatch: expected 0x%h, got 0x%h",
               expected_mem[3], rd);
      end
    end
    send_nack();
    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 8: Verify GMA_ACK state before ACK, DATA state after ACK
    // ============================================
    test_num = 8;
    $display("TEST %0d: Verify state sequence: get_mem_adr -> gma_ack -> data", test_num);

    // Start condition
    gen_start();

    // Send slave address + write bit
    send_byte({I2C_ADR, 1'b0});

    // After address ACK, should be in get_mem_adr state
    check_ack();
    check_state(get_mem_adr, "After slave address ACK, should be in get_mem_adr state");

    // Send memory address (8 bits)
    send_byte(8'h01);

    // After 8 bits, before ACK, should be in gma_ack state
    check_gma_ack_before_ack();

    // Verify mem_adr is loaded
    check_mem_adr(8'h01, "mem_adr should be 0x01 in gma_ack state");

    // Now perform the ACK
    check_ack();

    // After ACK, should be in data state
    check_state(data, "After memory address ACK, should be in data state");

    // Send one data byte and stop
    write_data_byte(8'hFF);
    expected_mem[1] = 8'hFF;
    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 9: Read operation after write (no GMA_ACK for read)
    // ============================================
    test_num = 9;
    $display("TEST %0d: Read operation state transitions", test_num);

    // First write data to address 0x00
    write_addr_phase(8'h00);
    write_data_byte(8'h5A);
    expected_mem[0] = 8'h5A;
    gen_stop();

    // Now read from address 0x00 using repeated start
    gen_start();
    send_byte({I2C_ADR, 1'b0});
    check_ack();
    send_byte(8'h00);
    check_ack(); // Memory address ACK -> transitions to data state

    // Repeated start
    gen_start();

    // Send read command
    send_byte({I2C_ADR, 1'b1});
    check_ack();

    // After read address ACK, DUT should go to data state to send data
    check_state(data, "After read address ACK, should be in data state");

    // Read byte
    begin
      reg [7:0] rd;
      read_byte(rd);
      if (rd !== expected_mem[0]) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Read data mismatch: expected 0x%h, got 0x%h",
               expected_mem[0], rd);
      end
    end

    // Send NACK
    send_nack();

    // After NACK, should go to data_ack or idle
    // Check state after NACK
    check_state(data_ack, "After NACK, should be in data_ack state");

    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // All tests passed
    // ============================================
    $display("ALL TESTS PASSED");
    $display("PASS: [REQ_GMA_ACK_STATE]");
    $finish;
  end

endmodule
